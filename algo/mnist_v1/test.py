import torch
from torch.autograd import Variable
from DNN_printer import DNN_printer
from tqdm import tqdm

import dataset
import model

BATCH_SIZE = 1024
DATA_ROOT = '/home/zhaowenyao/Dataset'
PTH_PATH  = "log/MLP_v1.2/best-115.pth"

_, test_loader = dataset.get(batch_size=BATCH_SIZE, data_root=DATA_ROOT, num_workers=16)

net = model.mnist(input_dims=784, n_hiddens=[64, 64, 32, 16], n_class=10)
net.load_state_dict(torch.load(PTH_PATH))
net = net.eval().cuda()

DNN_printer(net, (1,1,28,28), batch_size=1)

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
