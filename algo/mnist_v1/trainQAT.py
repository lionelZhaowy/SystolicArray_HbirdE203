import argparse
import os
import time

from utee import misc
import torch
import torch.nn.functional as F
import torch.optim as optim
from torch.utils.tensorboard import SummaryWriter
from torchvision import datasets, transforms

from mqbench.prepare_by_platform import prepare_by_platform, BackendType
from mqbench.utils.state import enable_calibration, enable_quantization

import model

parser = argparse.ArgumentParser(description='PyTorch MNIST Example')
parser.add_argument('--wd', type=float, default=0.0001, help='weight decay')
parser.add_argument('--batch_size', type=int, default=1024, help='input batch size for training (default: 64)')
parser.add_argument('--epochs', type=int, default=200, help='number of epochs to train (default: 10)')
parser.add_argument('--lr', type=float, default=0.001, help='learning rate (default: 1e-3)')
parser.add_argument('--gpu', default=None, help='index of gpus to use')
parser.add_argument('--seed', type=int, default=117, help='random seed (default: 1)')
parser.add_argument('--log_interval', type=int, default=10,  help='how many batches to wait before logging training status')
parser.add_argument('--test_interval', type=int, default=5,  help='how many epochs to wait before another test')
parser.add_argument('--logdir', default='./log/MLP_v1.1_QAT', help='folder to save to the log')
parser.add_argument('--data_root', default=os.environ.get('MNIST_DATA_ROOT', './data'), help='folder to save the model')
parser.add_argument('--decreasing_lr', default='80,120', help='decreasing strategy')
parser.add_argument('--pretrained_pth', default='log/MLP_v1.1/best-185-new.pth', help='the pretrained model path')
parser.add_argument('--calibrate', default=True, help='whether to calibrate the model')
args = parser.parse_args()
args.logdir = os.path.join(os.path.dirname(__file__), args.logdir)
misc.logger.init(args.logdir, 'train_log')
print = misc.logger.info

BackendMap = {
    'tensorrt':BackendType.Tensorrt,
    'nnie':BackendType.NNIE,
    'ppl':BackendType.PPLW8A16,
    'snpe':BackendType.SNPE,
    'vitis':BackendType.Vitis,
    'tengine_u8':BackendType.Tengine_u8
}

prepare_custom_config_dict = dict(extra_qconfig_dict={
                                    'w_observer': 'MinMaxObserver',
                                    'a_observer': 'EMAMinMaxObserver',
                                    'w_fakequantize': 'LearnableFakeQuantize',
                                    'a_fakequantize': 'LearnableFakeQuantize',
                                    'w_qscheme': {
                                       'bit': 8,
                                       'symmetry': True,
                                       'per_channel': False,
                                       'pot_scale': False
                                    },
                                    'a_qscheme': {
                                       'bit': 8,
                                       'symmetry': True,
                                       'per_channel': False,
                                       'pot_scale': False
                                    }
                                },
                                extra_quantizer_dict={
                                    'additional_node_name': ['input', 'output'],
                                    'additional_function_type': [torch.cat, torch.add, torch.matmul, torch.sigmoid, torch.softmax],
                                    'additional_module_type': (torch.nn.ReLU, torch.nn.Sigmoid, torch.nn.Softmax, torch.nn.Linear, torch.nn.LayerNorm),
                                }
                            )

quant_backend = BackendMap['tensorrt'] #['tensorrt', 'nnie', 'ppl', 'snpe', 'vitis', 'tengine_u8']

def calibrate(cali_loader, net, cali_num=500):
    net.eval()
    print("Start calibration ...")
    with torch.no_grad():
        for i, (data, _) in enumerate(cali_loader):
            data = data.cuda() if args.cuda else data
            _ = net(data)
            print(f"Calibration ==> {i+1}")
            if i >= cali_num:
                print("Calibrate on whole cali_loader.")
                break
    print("End calibration.")
    return

# select gpu
args.gpu = [0]
# args.ngpu = len(args.gpu)

# logger
misc.ensure_dir(args.logdir)
writer = SummaryWriter(args.logdir)
print("=================FLAGS==================")
for k, v in args.__dict__.items():
    print('{}: {}'.format(k, v))
print("========================================")

# seed
args.cuda = torch.cuda.is_available()
torch.manual_seed(args.seed)
if args.cuda:
    torch.cuda.manual_seed(args.seed)

# data loader
train_loader = torch.utils.data.DataLoader(
    datasets.MNIST(root=args.data_root, train=True, download=True,
                    transform=transforms.Compose([
                        transforms.ToTensor(),
                        transforms.Normalize((0.5,), (0.5,))
                    ])),batch_size=args.batch_size, shuffle=True)

test_loader = torch.utils.data.DataLoader(
    datasets.MNIST(root=args.data_root, train=False, download=True,
                    transform=transforms.Compose([
                        transforms.ToTensor(),
                        transforms.Normalize((0.5,), (0.5,))
                    ])),batch_size=args.batch_size, shuffle=True)

# model
net = model.mnist(input_dims=784, n_hiddens=[64, 64, 32, 16], n_class=10)
net.load_state_dict(torch.load(args.pretrained_pth))

net = prepare_by_platform(net, quant_backend, prepare_custom_config_dict)

net = torch.nn.DataParallel(net, device_ids=args.gpu)
if args.cuda:
    net.cuda()

if args.calibrate:
    cali_loader = torch.utils.data.DataLoader(
        datasets.MNIST(root=args.data_root, train=True, download=True,
                        transform=transforms.Compose([
                            transforms.ToTensor(),
                            transforms.Normalize((0.5,), (0.5,))
                        ])),batch_size=args.batch_size, shuffle=True)
    enable_calibration(net)
    calibrate(cali_loader, net)
    torch.save(net.state_dict(), os.path.join(args.logdir, 'calibrated.pth'))

# optimizer
optimizer = optim.SGD(net.parameters(), lr=args.lr, weight_decay=args.wd, momentum=0.9)
decreasing_lr = list(map(int, args.decreasing_lr.split(',')))
print('decreasing_lr: ' + str(decreasing_lr))
best_acc, old_file = 0, None
t_begin = time.time()

enable_quantization(net)
try:
    # ready to go
    for epoch in range(args.epochs):
        net.train()
        if epoch in decreasing_lr:
            optimizer.param_groups[0]['lr'] *= 0.1
        writer.add_scalar('learning_rate', optimizer.param_groups[0]['lr'], epoch)
        for batch_idx, (data, target) in enumerate(train_loader):
            indx_target = target.clone()
            if args.cuda:
                data, target = data.cuda(), target.cuda()

            optimizer.zero_grad()
            output = net(data)
            loss = F.cross_entropy(output, target)
            loss.backward()
            optimizer.step()

            if batch_idx % args.log_interval == 0 and batch_idx > 0:
                pred = output.data.max(1)[1]  # get the index of the max log-probability
                correct = pred.cpu().eq(indx_target).sum().item()
                acc = correct * 1.0 / len(data)
                writer.add_scalar('train_loss', loss.item(), epoch*len(train_loader)+batch_idx)
                writer.add_scalar('train_acc', acc, epoch*len(train_loader)+batch_idx)

        elapse_time = time.time() - t_begin
        speed_epoch = elapse_time / (epoch + 1)
        speed_batch = speed_epoch / len(train_loader)
        eta = speed_epoch * args.epochs - elapse_time
        print("Elapsed {:.2f}s, {:.2f} s/epoch, {:.2f} s/batch, ets {:.2f}s".format(
            elapse_time, speed_epoch, speed_batch, eta))
        misc.model_snapshot(net, os.path.join(args.logdir, 'latest.pth'))

        if epoch % args.test_interval == 0:
            net.eval()
            test_loss = 0
            correct = 0
            for data, target in test_loader:
                indx_target = target.clone()
                if args.cuda:
                    data, target = data.cuda(), target.cuda()
                output = net(data)
                test_loss += F.cross_entropy(output, target).item()
                pred = output.data.max(1)[1]  # get the index of the max log-probability
                correct += pred.cpu().eq(indx_target).sum().item()

            test_loss = test_loss / len(test_loader) # average over number of mini-batch
            acc = 100. * correct / len(test_loader.dataset)
            writer.add_scalar('test_loss', test_loss, epoch)
            writer.add_scalar('test_acc', acc, epoch)
            if acc > best_acc:
                new_file = os.path.join(args.logdir, 'best-{}.pth'.format(epoch))
                misc.model_snapshot(net, new_file, old_file=old_file, verbose=True)
                best_acc = acc
                old_file = new_file
except Exception as e:
    import traceback
    traceback.print_exc()
finally:
    print("Total Elapse: {:.2f}, Best Result: {:.3f}%".format(time.time()-t_begin, best_acc))

