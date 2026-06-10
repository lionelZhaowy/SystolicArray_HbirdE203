import torch
from torch.autograd import Variable
from torchvision import datasets, transforms
from DNN_printer import DNN_printer
from tqdm import tqdm

import model

BATCH_SIZE = 2048
DATA_ROOT = '/home/zhaowenyao/Dataset'
PTH_PATH_OLD  = "log/MLP_v1.1/best-185.pth"
PTH_PATH_NEW  = "log/MLP_v1.1/best-185-new.pth"
norm_old = (0.1307, 0.3081) # the original normalization for MNIST dataset, i.e., (mean, std)
norm_new = (0.5, 0.5) # the new normalization, i.e., (mean, std)

K = norm_new[1] / norm_old[1]
M = (norm_new[0] - norm_old[0]) / norm_old[1]


net = model.mnist(input_dims=784, n_hiddens=[64, 64, 32, 16], n_class=10)
net.load_state_dict(torch.load(PTH_PATH_OLD))
net = net.eval().cuda()

weight_old = net.model.fc1.weight.data
bias_old = net.model.fc1.bias.data
weight_new = weight_old * K
bias_new = bias_old * K + M * weight_old.sum(dim=1)
net.model.fc1.weight.data.copy_(weight_new)
net.model.fc1.bias.data.copy_(bias_new)
torch.save(net.state_dict(), PTH_PATH_NEW)

DNN_printer(net, (1,1,28,28), batch_size=1)


test_loader = torch.utils.data.DataLoader(
            datasets.MNIST(root=DATA_ROOT, train=False, download=True,
                           transform=transforms.Compose([
                                transforms.ToTensor(),
                                transforms.Normalize((0.5,), (0.5,))
                            ])),
            batch_size=BATCH_SIZE, shuffle=True)

correct = 0
for data, target in tqdm(test_loader):
	indx_target = target.clone()
	data, target = data.cuda(), target.cuda()
	data, target = Variable(data, volatile=True), Variable(target)
	output = net(data)
	pred = output.data.max(1)[1]  # get the index of the max log-probability
	correct += pred.cpu().eq(indx_target).sum()

acc = 100. * correct / len(test_loader.dataset)
print('Accuracy: {}/{} ({:.0f}%)'.format(correct, len(test_loader.dataset), acc))
