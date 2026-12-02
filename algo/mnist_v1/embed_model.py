"""Generate the two firmware includes from the five exported MNIST layers and input batch."""
import argparse
import re
from pathlib import Path


def initializer(text, name):
    match = re.search(r"\bint\s+" + name + r"\s*(?:\[[^\]]+\]\s*)*=\s*(\{.*?\}|-?\d+)\s*;", text, re.S)
    if match is None:
        raise ValueError(f"Missing C initializer for {name}")
    return match.group(1)


def count_values(value):
    return len(re.findall(r"0x[\da-fA-F]+|-?\d+", value))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--data", type=Path, default=Path(__file__).parent / "inference_C")
    parser.add_argument("--output", required=True, type=Path, help="MNIST application directory")
    args = parser.parse_args()
    layers = [(784, 64), (64, 64), (64, 32), (32, 16), (16, 10)]
    header = []
    for layer, (rows, columns) in enumerate(layers, 1):
        node = 2 * layer - 1
        source = (args.data / f"params{node}.txt").read_text(encoding="utf-8")
        weight = initializer(source, f"W_{node}")
        bias = initializer(source, f"B_{node}")
        if count_values(weight) != rows * ((columns + 3) // 4) or count_values(bias) != columns:
            raise ValueError(f"Unexpected dimensions for layer {layer}")
        header.extend([f"int W_{layer}[N_LINEAR{layer}][RAW_PACK_OF_K_LINEAR{layer}] = {weight};",
                       f"int B_{layer}[K_LINEAR{layer}] = {bias};",
                       f"int M_{layer} = {int(initializer(source, f'M_{node}'))};",
                       f"int N_{layer} = {int(initializer(source, f'N_{node}'))};",
                       f"int ReLU_en_{layer} = {int(layer < 5)};",
                       f"int W_{layer}_pad[PAD_N_LINEAR{layer}][PACK_OF_K_LINEAR{layer}] = {{0}};",
                       f"int B_{layer}_pad[PAD_K_LINEAR{layer}] = {{0}};"])
    pixels = initializer((args.data / "input.txt").read_text(encoding="utf-8"), "input_img")
    if count_values(pixels) != 32 * 196:
        raise ValueError("Expected 32 images of 784 packed INT8 pixels each")
    args.output.mkdir(parents=True, exist_ok=True)
    (args.output / "mlp_param.h").write_text("\n".join(header) + "\n", encoding="utf-8")
    (args.output / "mnist_input.inc").write_text(
        "int input_img[M_LINEAR1][PACK_OF_N_LINEAR1] = " + pixels + ";\n", encoding="utf-8")


if __name__ == "__main__":
    main()
