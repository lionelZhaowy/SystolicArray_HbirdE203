import numpy as np
from typing import List, Dict, Optional, Tuple, Union
import torch
import onnx
from onnx.numpy_helper import from_array
from onnx.helper import get_attribute_value


def get_op_weight_dict(ox_model: onnx.ModelProto) -> Dict[str, np.ndarray]:
    weight_dict = dict()
    for node in ox_model.graph.initializer:
        weight_dict.update({node.name: node})
    return weight_dict

def get_node_shape_list(node: onnx.NodeProto) -> List[int]:
    dim_list = list()
    for dim_value in node.type.tensor_type.shape.dim:
        dim_list.append(dim_value.dim_value)
    if len(dim_list) == 0:
        dim_list = [0]
    return dim_list


def find_consumers(tensor_name: str, node_dict: Dict[str, onnx.NodeProto]) -> List[onnx.NodeProto]:
    """
    Get consumers of a given tensor node.
    """
    _consumers = list()
    for node_name, node in node_dict.items():
        if tensor_name in node.input:
            _consumers.append(node_name)
    return _consumers

def find_producers(tensor_name: str, node_dict: Dict[str, onnx.NodeProto]) -> List[onnx.NodeProto]:
    _providers = list()
    for node_name, node in node_dict.items():
        if tensor_name in node.output:
            _providers.append(node_name)
    return _providers

def get_ox_op_node_attr_dict(ox_node: onnx.NodeProto) -> Dict[str, List[int]]:
    attr_dict = {attr.name: get_attribute_value(attr) for attr in ox_node.attribute}
    attr_dict.update({"op_type": ox_node.op_type})  # must require op_type
    return attr_dict


class PyGraph(object):
    """
    A wrapper class of ONNX model for providing frequently-used APIs.
    """
    def __init__(self, ox_model: onnx.ModelProto) -> None:
        self._ox_model: onnx.ModelProto = ox_model

        self._op_node_dict: Dict[str, onnx.NodeProto] = {node.name: node for node in self._ox_model.graph.node}
        self._op_weight_dict: Dict[str, np.ndarray] = get_op_weight_dict(ox_model)
        self._tensor_shape_dict = {tensor_node.name: get_node_shape_list(tensor_node)
                                   for tensor_node in self._ox_model.graph.value_info}
        for out_node in self._ox_model.graph.output:
            self._tensor_shape_dict.update({out_node.name: get_node_shape_list(out_node)})
        for in_node in self._ox_model.graph.input:
            self._tensor_shape_dict.update({in_node.name: get_node_shape_list(in_node)})
        self._tensor_node = {tensor_node.name: tensor_node for tensor_node in self._ox_model.graph.value_info}

    @property
    def weight(self) -> Dict[str, onnx.NodeProto]:
        return self._op_weight_dict

    @property
    def tensor_shape(self) -> Dict[str, List[int]]:
        return self._tensor_shape_dict

    @property
    def op(self) -> Dict[str, onnx.NodeProto]:
        return self._op_node_dict

    @property
    def tensor(self) -> Dict[str, onnx.NodeProto]:
        return self._tensor_node

    @property
    def model(self) -> onnx.ModelProto:
        return self._ox_model

    def op_with_relu(self, op_node: onnx.NodeProto) -> bool:
        out_data_node_name = op_node.output[0]
        if self.tensor.get(out_data_node_name) is None:
            all_relu = False
        else:
            next_ops = find_consumers(self.tensor[out_data_node_name].name, self.op)
            all_relu = True
            for op in next_ops:
                # TODO: check conditions need more general.
                all_relu = all_relu and self.op[op].op_type == 'Clip'
        return all_relu

    def op_act(self, op_node: onnx.NodeProto) -> Optional[str]:
        out_data_node_name = op_node.output[0]
        if self.tensor.get(out_data_node_name) is None:
            return None
        else:
            next_ops = find_consumers(self.tensor[out_data_node_name].name, self.op)
            for op in next_ops:
                if self.op[op].op_type == 'Clip':
                    return 'relu6'
                elif self.op[op].op_type == 'Relu':
                    return 'relu'
        return None
    
    def find_next_quantize_op(self, quant_op_type: list, out_data_node_name: str) -> Optional[str]:
        next_ops = find_consumers(out_data_node_name, self.op)
        while(1):
            if self.op[next_ops[0]].op_type in quant_op_type:
                raise TypeError("Find Quant Node {} in graph before DequantizeLinear/QuantizeLinear Node.".format(self.op[next_ops[0]].name))
            elif self.op[next_ops[0]].op_type not in ['QuantizeLinear', 'DequantizeLinear']:
                next_ops = find_consumers(self.op[next_ops[0]].output[0], self.op)
            else:
                return next_ops[0]

    def find_pre_quantize_op(self, in_data_node_name: str) -> Optional[str]:
        pre_ops = find_producers(in_data_node_name, self.op)
        if self.op[pre_ops[0]].op_type in ['QuantizeLinear', 'DequantizeLinear']:
            return pre_ops[0]
        else:
            raise TypeError("Not Find QuantizeLinear/DequantizeLinear Node in graph before {} Node.".format(self.op[pre_ops[0]].name))

    def node_attr(self, node_name: str) -> Dict[str, List]:
        return get_ox_op_node_attr_dict(self.op[node_name])

    @property
    def input(self) -> List[str]:
        return [inp.name for inp in self._ox_model.graph.input]

    @property
    def output(self) -> List[str]:
        return [inp.name for inp in self._ox_model.graph.output]

    def update_node(self, weight_name: str, weight: np.ndarray) -> None:
        named_weight = from_array(weight, weight_name)
        self._op_weight_dict[weight_name].CopyFrom(named_weight)



def pure_quantize(tensor: Union[torch.Tensor, np.ndarray],
                  scale: Union[torch.Tensor, np.ndarray, float],
                  bit_width: int) -> Union[torch.Tensor, np.ndarray]:
    """
    Quantize the given tensor `tensor` and scaling factor `scale` to the upper and lower
    boundary using the bit width `bit_width`.

    Args:
        tensor: input tensor requires to be quantized, should be torch.Tensor or np.ndarray
        scale: scaling factor
    Returns:
        scaled and quantized tensor (with clipping)
    """
    assert isinstance(tensor, (np.ndarray, torch.Tensor)), "Unsupported data type, "\
        "np.ndarray or torch.Tensor expected, but get {}".format(type(tensor))
    assert isinstance(scale, (np.ndarray, torch.Tensor, float)), "Input scaling factor should be "\
        "type of [np.ndarray, torch.Tensor, float], but get {}".format(type(scale))
    max_v, min_v = 2 ** (bit_width - 1) - 1, -2 ** (bit_width - 1)
    
    scaled_tensor = tensor * scale
    if isinstance(tensor, np.ndarray):
        # 计算截断数值个数和比例
        pos_clipped = np.sum(scaled_tensor > max_v)
        neg_clipped = np.sum(scaled_tensor < min_v)
        total_elements = scaled_tensor.size
        pos_ratio = pos_clipped / total_elements * 100
        neg_ratio = neg_clipped / total_elements * 100

        if pos_ratio > 0.5 or neg_ratio > 0.5:
            print("Scaled tensor values exceed quantization range: min_v={}, max_v={}".format(min_v, max_v))
            print("Positive clipped count: {}, ratio: {:.6f}%".format(pos_clipped, pos_ratio))
            print("Negative clipped count: {}, ratio: {:.6f}%".format(neg_clipped, neg_ratio))
        elif pos_ratio > 0 or neg_ratio > 0:
            print("Scaled tensor values exceed quantization range: min_v={}, max_v={}".format(min_v, max_v))
            print("Positive clipped count: {}, ratio: {:.6f}%".format(pos_clipped, pos_ratio))
            print("Negative clipped count: {}, ratio: {:.6f}%".format(neg_clipped, neg_ratio))
        return np.round(np.clip(scaled_tensor, min_v, max_v))
    else:
        # 计算截断数值个数和比例
        pos_clipped = torch.sum(scaled_tensor > max_v).item()
        neg_clipped = torch.sum(scaled_tensor < min_v).item()
        total_elements = scaled_tensor.numel()
        pos_ratio = pos_clipped / total_elements * 100
        neg_ratio = neg_clipped / total_elements * 100

        if pos_ratio > 0.5 or neg_ratio > 0.5:
            print("Scaled tensor values exceed quantization range: min_v={}, max_v={}".format(min_v, max_v))
            print("Positive clipped count: {}, ratio: {:.6f}%".format(pos_clipped, pos_ratio))
            print("Negative clipped count: {}, ratio: {:.6f}%".format(neg_clipped, neg_ratio))
        elif pos_ratio > 0 or neg_ratio > 0:
            print("Scaled tensor values exceed quantization range: min_v={}, max_v={}".format(min_v, max_v))
            print("Positive clipped count: {}, ratio: {:.6f}%".format(pos_clipped, pos_ratio))
            print("Negative clipped count: {}, ratio: {:.6f}%".format(neg_clipped, neg_ratio))
        return torch.round(torch.clamp(scaled_tensor, min_v, max_v))
    

def compute_mul_shift(s1: float, s2: float, s3: float) -> Tuple[float]:
    """
    Function to compute multiplier and shift parameters proposed in paper:
        Quantization and Training of Neural Networks for Efficient Integer-Arithmetic-Only Inference
    The details of the concrete meaning of multiplier and shift can be found the above reference.
    ZhaoWenyao: 更新了mul和sft的计算方式
    """
    assert isinstance(s1, float) and isinstance(s2, float) \
           and isinstance(s3, float)
    if s3 == 0:
        s3 = 10e-7  # eps for safe division.
    re_scale = 1 / (s1 * s2 / s3)
    shift_list = list(range(1, 23))

    m_s_list = []
    for shift in shift_list:
        mul = np.round((2 ** shift) * re_scale)
        err = np.abs(mul / (2 ** shift) - re_scale)
        m_s_list.append([mul, shift, err])

    mul_range_safe = False
    final_list = []
    for item in m_s_list:
        if 100 <= item[0] <= 512:
            mul_range_safe = True
            final_list.append(item)
    if mul_range_safe is False:
        print("Multiplier is out of numeric range - "
                       "[s1: {:>.3f}, s2: {:>.3f}, s3: {:>.3f}]".format(s1, s2, s3))
        err_res = np.asarray(m_s_list).astype(np.float32)
    else:
        err_res = np.asarray(final_list).astype(np.float32)
    idx = err_res[:, 2].argmin()
    mul, shift = float(err_res[idx][0]), float(err_res[idx][1])
    return mul, shift

