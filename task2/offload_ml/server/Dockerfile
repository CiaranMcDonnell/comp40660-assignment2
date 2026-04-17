# Edge node: lightweight MobileNetV2 inference server.
# tflite-runtime + Pillow keeps the image under ~200 MB and avoids pulling
# full TensorFlow, which is more realistic for a MEC edge node.
FROM python:3.11-slim

RUN apt-get update -y \
 && apt-get install -y --no-install-recommends curl \
 && rm -rf /var/lib/apt/lists/*

WORKDIR /app
RUN pip install --no-cache-dir \
      numpy==1.26.4 \
      Pillow==11.3.0 \
      tflite-runtime==2.14.0

# Pre-download a quantised MobileNetV2 TFLite model + ImageNet labels
# so the container can run offline after build.
RUN curl -fsSL -o model.tgz \
      https://storage.googleapis.com/download.tensorflow.org/models/tflite_11_05_08/mobilenet_v2_1.0_224_quant.tgz \
  && tar -xzf model.tgz mobilenet_v2_1.0_224_quant.tflite \
  && mv mobilenet_v2_1.0_224_quant.tflite model.tflite \
  && rm model.tgz \
  && curl -fsSL -o labels.txt \
      https://storage.googleapis.com/download.tensorflow.org/data/ImageNetLabels.txt

COPY ml_server.py /app/ml_server.py
CMD ["python3", "/app/ml_server.py"]
