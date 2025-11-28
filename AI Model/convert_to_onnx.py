# convert_to_onnx.py
import torch
import torch.nn as nn
import sys
import onnx
from onnx import version_converter, helper

class AccentClassifier(nn.Module):
    def __init__(self, input_dim):
        super().__init__()
        self.model = nn.Sequential(
            nn.Linear(input_dim, 256),
            nn.ReLU(),
            nn.Linear(256, 64),
            nn.ReLU(),
            nn.Linear(64, 2)
        )

    def forward(self, x):
        return self.model(x)

def export_onnx_model():
    print(f"Python version: {sys.version}")
    print(f"PyTorch version: {torch.__version__}")
    print(f"ONNX version: {onnx.__version__}")

    # Load model
    model = AccentClassifier(input_dim=2048)
    try:
        model.load_state_dict(torch.load("accent_classifier.pth"))
        model.eval()
        print("✅ Model loaded successfully")
    except Exception as e:
        print(f"❌ Failed to load model: {e}")
        return

    # Create dummy input
    dummy_input = torch.randn(1, 2048)

    # Export to ONNX
    try:
        torch.onnx.export(
            model,
            dummy_input,
            "accent_model.onnx",
            export_params=True,
            opset_version=18,  # Recommended for PyTorch 2.7+
            input_names=["input_features"],
            output_names=["accent_scores"],
            dynamic_axes={
                'input_features': {0: 'batch_size'},
                'accent_scores': {0: 'batch_size'}
            },
            training=torch.onnx.TrainingMode.EVAL,
            do_constant_folding=True,
            verbose=True
        )
        print("✅ ONNX export completed")
    except Exception as e:
        print(f"❌ ONNX export failed: {e}")
        return

    # Verify and optimize the model
    try:
        model = onnx.load("accent_model.onnx")
        onnx.checker.check_model(model)
        print("✅ ONNX model verified")

        # Convert to latest opset if needed
        if model.opset_import[0].version < 18:
            converted_model = version_converter.convert_version(model, 18)
            onnx.save(converted_model, "accent_model_v18.onnx")
            print("✅ Model converted to opset 18")
    except Exception as e:
        print(f"⚠️ ONNX verification failed: {e}")

if __name__ == "__main__":
    export_onnx_model()