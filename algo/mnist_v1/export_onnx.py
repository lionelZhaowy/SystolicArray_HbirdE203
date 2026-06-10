import os
import torch

from mqbench_export.convert_deploy import convert_deploy
from mqbench_export.prepare_by_platform import prepare_by_platform, BackendType
# from mqbench.convert_deploy import convert_deploy
# from mqbench.prepare_by_platform import prepare_by_platform, BackendType


import model
from utee.misc import load_pretrain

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


if __name__ == '__main__':
    deploy_weight_path = './log/MLP_v1.1_QAT/best-105.pth'
    onnx_dir = './onnx'
    onnx_prefix = 'MNIST_MLP'
    image_size = 28

    net = model.mnist(input_dims=784, n_hiddens=[64, 64, 32, 16], n_class=10)
    net.eval()
    net = prepare_by_platform(net, quant_backend, prepare_custom_config_dict)
    net.cuda()
    load_pretrain(net, deploy_weight_path)
    if os.path.exists(onnx_dir) is False:
        os.makedirs(onnx_dir)
    convert_deploy(
        net,
        quant_backend,
        input_shape_dict={'data': [32, 1, image_size, image_size]},
        # input_shape_dict={'data': [1, image_size*image_size]}, # input flaten data
        output_path=onnx_dir,
        model_name=onnx_prefix,
        input_names=['input'],
        output_names=['output'],
    )
