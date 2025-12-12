# Use a small Python base
FROM python:3.11-slim

# ---- System packages for OCR and Pillow wheel builds ----
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
      build-essential \
      libjpeg-dev \
      zlib1g-dev \
      libtiff-dev \
      libfreetype6-dev \
      liblcms2-dev \
      libopenjp2-7-dev \
      tesseract-ocr \
      tesseract-ocr-eng \
      poppler-utils \
      ca-certificates \
      wget && \
    rm -rf /var/lib/apt/lists/*

WORKDIR /app

# Copy requirements and handle possible UTF-16 BOM
COPY requirements.txt /app/requirements.txt

# Safely decode requirements (handles UTF-16 BOM that your file had)
RUN python - <<'PY'
import io
data = open('requirements.txt','rb').read()
for enc in ('utf-8','utf-16','latin-1'):
    try:
        s = data.decode(enc)
        open('requirements_parsed.txt','w',encoding='utf-8').write(s)
        print('decoded with', enc)
        break
    except:
        pass
PY

# Install Python dependencies
RUN python -m pip install --upgrade pip setuptools wheel && \
    python -m pip install -r requirements_parsed.txt

# Ensure python-pptx, pytesseract, Pillow are present (idempotent if already in requirements)
RUN python -m pip install python-pptx pytesseract Pillow

# Copy project files
COPY . /app

# Create a non-root user (optional but safer)
RUN useradd -m appuser && chown -R appuser:appuser /app
USER appuser

# Default command — run the CLI
ENTRYPOINT ["python", "src/main.py"]
