# 📦 Catalog Cropper API

Microservicio construido con **FastAPI + YOLO11 + CUDA** para detectar y recortar productos
automáticamente desde imágenes de catálogos. Diseñado para integrarse con flujos de **n8n**
y procesar grandes volúmenes de imágenes en batch.

---

## 🚀 Características

- Detección automática de productos con YOLO11 (sin coordenadas fijas)
- Aceleración GPU con CUDA (NVIDIA RTX) y FP16
- API REST lista para conectarse con n8n via HTTP Request node
- Procesamiento en batch de miles de imágenes
- Recortes guardados automáticamente con nombres únicos por catálogo

---

## 🛠️ Requisitos

- Python 3.10+
- NVIDIA GPU con CUDA 12.x (probado en RTX 3050 Laptop 6GB)
- CUDA Toolkit instalado → https://developer.nvidia.com/cuda-downloads
- Windows 10/11

---

## 📁 Estructura del proyecto
catalog-cropper/
├── venv/ # entorno virtual (no incluido en git)
├── app/
│ ├── main.py # FastAPI entry point
│ ├── routers/
│ │ └── crop.py # endpoint de recorte
│ ├── services/
│ │ └── detector.py # lógica YOLO11 + recorte
│ └── core/
│ └── config.py # configuración general
├── output/ # recortes generados (no incluido en git)
├── models/ # archivos .pt de YOLO (no incluidos en git)
├── .env # variables de entorno
├── requirements.txt
├── run.sh
└── README.md

---

## ⚙️ Instalación

### 1. Clona el repositorio

```bash
git clone https://github.com/tu-usuario/catalog-cropper.git
cd catalog-cropper
```

### 2. Crea y activa el entorno virtual

```bash
python -m venv venv

# Windows
venv\Scripts\activate
```

### 3. Instala PyTorch con CUDA

> Primero verifica tu versión de CUDA con `nvidia-smi` (esquina superior derecha).

```bash
# CUDA 12.6 (más común en drivers recientes)
pip install torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cu126

# CUDA 12.4
pip install torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cu124
```

Verifica que CUDA esté activo:

```bash
python -c "import torch; print(torch.cuda.is_available()); print(torch.cuda.get_device_name(0))"
# True
# NVIDIA GeForce RTX 3050 Laptop GPU
```

### 4. Instala el resto de dependencias

```bash
pip install -r requirements.txt
```

### 5. Descarga el modelo YOLO11

```bash
python -c "from ultralytics import YOLO; YOLO('yolo11s.pt')"
```

Mueve el archivo `yolo11s.pt` descargado a la carpeta `models/`.

---

## 🔧 Configuración

Edita el archivo `.env` para ajustar parámetros:

```env
MODEL_PATH=models/yolo11s.pt
OUTPUT_DIR=output
CONF_THRESHOLD=0.4
IMG_SIZE=640
HALF_PRECISION=true
```

| Variable | Descripción | Default |
|---|---|---|
| `MODEL_PATH` | Ruta al modelo YOLO11 | `models/yolo11s.pt` |
| `OUTPUT_DIR` | Carpeta de recortes generados | `output` |
| `CONF_THRESHOLD` | Confianza mínima de detección (0.0–1.0) | `0.4` |
| `IMG_SIZE` | Tamaño de imagen para inferencia | `640` |
| `HALF_PRECISION` | FP16 para mayor velocidad en GPU | `true` |

---

## ▶️ Ejecución

```bash
# Windows (con venv activado)
uvicorn app.main:app --host 0.0.0.0 --port 8000

# O con el script
bash run.sh
```

El servidor queda disponible en `http://localhost:8000`

Documentación interactiva: `http://localhost:8000/docs`

---

## 📡 Uso de la API

### `GET /health`
Verifica que el servidor esté corriendo.

```json
{ "status": "ok" }
```

### `POST /crop/`
Recibe una imagen de catálogo y devuelve los recortes de productos detectados.

**Request** — `multipart/form-data`:

| Campo | Tipo | Descripción |
|---|---|---|
| `file` | imagen (jpg/png) | Imagen del catálogo |
| `catalog_name` | string | Nombre identificador del catálogo |

**Response**:

```json
{
  "catalogo": "catalogo_001",
  "total_productos": 4,
  "recortes": [
    {
      "producto_id": 0,
      "archivo": "catalogo_001_producto_0_a3f9c1.jpg",
      "coords": { "x1": 45, "y1": 120, "x2": 310, "y2": 400 }
    }
  ]
}
```

Los archivos recortados se guardan automáticamente en la carpeta `output/`.

---

## 🔗 Integración con n8n

Configura un nodo **HTTP Request** en tu workflow de n8n:

| Campo | Valor |
|---|---|
| Method | `POST` |
| URL | `http://localhost:8000/crop/` |
| Body Content Type | `multipart/form-data` |
| Campo `file` | Binary data de la imagen |
| Campo `catalog_name` | `={{ $json.nombre_catalogo }}` |

**Flujo recomendado en n8n:**
[Trigger] → [Split in Batches: 10 imgs] → [HTTP Request → /crop/]
→ [Split Out: recortes] → [Destino: S3 / Drive / DB]


---

## ⚡ Rendimiento estimado (RTX 3050 6GB + CUDA + FP16)

| Configuración | Tiempo por imagen | 45,000 imágenes |
|---|---|---|
| CPU solo | ~2,000 ms | ~25 horas |
| RTX 3050 FP32 | ~25 ms | ~19 minutos |
| RTX 3050 FP16 ✅ | ~15 ms | ~11 minutos |

---

## 📌 Notas adicionales

- La carpeta `output/` y `models/` están en `.gitignore`, no se suben al repositorio.
- El modelo YOLO11 se carga **una sola vez** al iniciar el servidor para maximizar rendimiento.
- Si los resultados de detección no son precisos para tus catálogos específicos,
  considera hacer fine-tuning con 100–200 imágenes propias etiquetadas.
- Para procesar catálogos en PDF, conviértelos primero a imágenes con `pdf2image`
  antes de enviarlos al endpoint.

---

## 🧰 Stack tecnológico

| Herramienta | Uso |
|---|---|
| FastAPI | API REST del microservicio |
| Ultralytics YOLO11 | Detección de objetos |
| PyTorch + CUDA | Aceleración GPU |
| Pillow / OpenCV | Procesamiento de imágenes |
| n8n | Orquestación del workflow |