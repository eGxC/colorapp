# ColorCraft - AI Pipeline Specification

Version: 1.0.0
Date: January 2025

---

## 1. Pipeline Overview

### 1.1 High-Level Architecture

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                           AI PIPELINE ARCHITECTURE                           │
└─────────────────────────────────────────────────────────────────────────────┘

                              INPUT SOURCES
                    ┌────────────────┬────────────────┐
                    │   Photo Upload │  Text Prompt   │
                    └───────┬────────┴───────┬────────┘
                            │                │
                            ▼                ▼
                    ┌───────────────────────────────┐
                    │      INPUT VALIDATION         │
                    │  • File type check            │
                    │  • Size limits                │
                    │  • Content moderation         │
                    └───────────────┬───────────────┘
                                    │
            ┌───────────────────────┴───────────────────────┐
            │                                               │
            ▼                                               ▼
    ┌───────────────────┐                       ┌───────────────────┐
    │   IMAGE PIPELINE  │                       │   TEXT PIPELINE   │
    │                   │                       │                   │
    │  ┌─────────────┐  │                       │  ┌─────────────┐  │
    │  │Preprocessing│  │                       │  │ Prompt Eng. │  │
    │  └──────┬──────┘  │                       │  └──────┬──────┘  │
    │         │         │                       │         │         │
    │  ┌──────▼──────┐  │                       │  ┌──────▼──────┐  │
    │  │Edge Detect. │  │                       │  │  SD + ControlNet│
    │  └──────┬──────┘  │                       │  │  (Generate)  │  │
    │         │         │                       │  └──────┬──────┘  │
    │  ┌──────▼──────┐  │                       │         │         │
    │  │ControlNet   │  │                       └─────────┼─────────┘
    │  │ Line Art    │  │                                 │
    │  └──────┬──────┘  │                                 │
    │         │         │                                 │
    └─────────┼─────────┘                                 │
              │                                           │
              └─────────────────┬─────────────────────────┘
                                │
                        ┌───────▼───────┐
                        │POST-PROCESSING│
                        │ • Clean lines │
                        │ • Sharpen     │
                        │ • Resize      │
                        │ • Optimize    │
                        └───────┬───────┘
                                │
                        ┌───────▼───────┐
                        │    OUTPUT     │
                        │ • PNG export  │
                        │ • Thumbnails  │
                        │ • S3 upload   │
                        └───────────────┘
```

### 1.2 Pipeline Components

| Component | Purpose | Technology | Hardware |
|-----------|---------|------------|----------|
| Input Validation | Content checks | Python + PIL | CPU |
| Preprocessing | Image preparation | OpenCV, PIL | CPU |
| Edge Detection | Extract edges | Canny, HED | CPU/GPU |
| ControlNet | Line art generation | Diffusers, PyTorch | GPU |
| Stable Diffusion | Text-to-image | SDXL, Diffusers | GPU |
| Post-processing | Output cleanup | OpenCV, PIL | CPU |
| Vectorization | SVG conversion | Potrace, svgwrite | CPU |

---

## 2. Model Specifications

### 2.1 Primary Models

```yaml
models:
  # Base Model
  stable_diffusion:
    name: "stabilityai/stable-diffusion-xl-base-1.0"
    type: "SDXL"
    vram_required: "8GB"
    precision: "fp16"
    use_case: "Text-to-image generation"

  # ControlNet for Line Art
  controlnet_lineart:
    name: "lllyasviel/control_v11p_sd15_lineart"
    # Alternative: "kataragi/ControlNet-LineartXL"
    type: "ControlNet"
    vram_required: "2GB (additional)"
    precision: "fp16"
    use_case: "Photo to line art conversion"

  controlnet_canny:
    name: "lllyasviel/control_v11p_sd15_canny"
    type: "ControlNet"
    vram_required: "2GB (additional)"
    precision: "fp16"
    use_case: "Edge-based generation"

  # Preprocessors
  lineart_preprocessor:
    name: "lllyasviel/Annotators"
    models:
      - "lineart_standard"
      - "lineart_anime"
      - "lineart_coarse"

  # Upscaler (optional)
  esrgan:
    name: "ai-forever/Real-ESRGAN"
    vram_required: "1GB"
    use_case: "Resolution upscaling"
```

### 2.2 Model Loading Strategy

```python
from diffusers import (
    StableDiffusionXLPipeline,
    ControlNetModel,
    StableDiffusionControlNetPipeline,
    AutoencoderKL,
)
import torch

class ModelManager:
    """Manages model loading and caching for GPU efficiency."""

    def __init__(self, device: str = "cuda"):
        self.device = device
        self._models = {}
        self._last_used = {}

    def load_controlnet_lineart(self) -> StableDiffusionControlNetPipeline:
        """Load ControlNet pipeline for line art generation."""
        cache_key = "controlnet_lineart"

        if cache_key not in self._models:
            # Load ControlNet
            controlnet = ControlNetModel.from_pretrained(
                "lllyasviel/control_v11p_sd15_lineart",
                torch_dtype=torch.float16,
            )

            # Load base pipeline with ControlNet
            pipe = StableDiffusionControlNetPipeline.from_pretrained(
                "runwayml/stable-diffusion-v1-5",
                controlnet=controlnet,
                torch_dtype=torch.float16,
                safety_checker=None,  # We handle content moderation separately
            )

            # Optimizations
            pipe.enable_model_cpu_offload()
            pipe.enable_xformers_memory_efficient_attention()

            pipe.to(self.device)
            self._models[cache_key] = pipe

        self._last_used[cache_key] = time.time()
        return self._models[cache_key]

    def load_sdxl_pipeline(self) -> StableDiffusionXLPipeline:
        """Load SDXL for text-to-image generation."""
        cache_key = "sdxl"

        if cache_key not in self._models:
            # Use VAE for better quality
            vae = AutoencoderKL.from_pretrained(
                "madebyollin/sdxl-vae-fp16-fix",
                torch_dtype=torch.float16
            )

            pipe = StableDiffusionXLPipeline.from_pretrained(
                "stabilityai/stable-diffusion-xl-base-1.0",
                vae=vae,
                torch_dtype=torch.float16,
                use_safetensors=True,
            )

            pipe.enable_model_cpu_offload()
            pipe.enable_xformers_memory_efficient_attention()

            self._models[cache_key] = pipe

        self._last_used[cache_key] = time.time()
        return self._models[cache_key]

    def unload_unused(self, max_age_seconds: int = 300):
        """Unload models not used recently to free VRAM."""
        current_time = time.time()
        to_unload = []

        for key, last_used in self._last_used.items():
            if current_time - last_used > max_age_seconds:
                to_unload.append(key)

        for key in to_unload:
            if key in self._models:
                del self._models[key]
                del self._last_used[key]
                torch.cuda.empty_cache()
```

---

## 3. Image-to-LineArt Pipeline

### 3.1 Pipeline Stages

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                    IMAGE TO LINE ART PIPELINE STAGES                         │
└─────────────────────────────────────────────────────────────────────────────┘

Stage 1: INPUT VALIDATION (CPU, ~100ms)
├── Check file format (JPEG, PNG, HEIC, WebP)
├── Verify dimensions (min 256x256, max 4096x4096)
├── Check file size (max 20MB)
└── NSFW detection (optional, using CLIP)

Stage 2: PREPROCESSING (CPU, ~500ms)
├── Read image with EXIF orientation correction
├── Convert to RGB if needed
├── Resize to target (1024x1024 maintaining aspect)
├── Apply slight denoising (fastNlMeansDenoising)
├── Normalize histogram for consistent processing
└── Auto-adjust brightness/contrast

Stage 3: EDGE DETECTION (CPU/GPU, ~1s)
├── Apply Canny edge detection (auto-threshold)
├── Or use ML-based edge detector (HED/PiDiNet)
├── Clean edges (morphological operations)
└── Prepare control image

Stage 4: LINE ART GENERATION (GPU, ~10-25s)
├── Load ControlNet lineart model
├── Apply style-specific parameters
├── Run diffusion (15-30 steps based on style)
├── Classifier-free guidance
└── Generate raw output

Stage 5: POST-PROCESSING (CPU, ~2s)
├── Convert to pure black & white
├── Remove gray tones (threshold)
├── Clean up artifacts
├── Sharpen lines
├── Remove noise specks
└── Apply style-specific filters

Stage 6: OUTPUT GENERATION (CPU/IO, ~3s)
├── Generate full-resolution PNG
├── Generate thumbnails (256px, 512px)
├── Calculate file sizes
├── Upload to S3
└── Update job status
```

### 3.2 Preprocessing Implementation

```python
import cv2
import numpy as np
from PIL import Image, ImageOps, ExifTags
from typing import Tuple

class ImagePreprocessor:
    """Handles image preprocessing for line art generation."""

    def __init__(
        self,
        target_size: int = 1024,
        denoise_strength: int = 10,
    ):
        self.target_size = target_size
        self.denoise_strength = denoise_strength

    def process(self, image: Image.Image) -> np.ndarray:
        """
        Full preprocessing pipeline.

        Args:
            image: PIL Image input

        Returns:
            Preprocessed numpy array ready for model
        """
        # Step 1: Fix orientation from EXIF
        image = self._fix_orientation(image)

        # Step 2: Convert to RGB
        if image.mode != 'RGB':
            image = image.convert('RGB')

        # Step 3: Resize maintaining aspect ratio
        image = self._resize_with_aspect(image, self.target_size)

        # Step 4: Convert to numpy for OpenCV
        img_array = np.array(image)

        # Step 5: Denoise
        img_array = cv2.fastNlMeansDenoisingColored(
            img_array,
            None,
            self.denoise_strength,
            self.denoise_strength,
            7,
            21
        )

        # Step 6: Enhance contrast (CLAHE)
        lab = cv2.cvtColor(img_array, cv2.COLOR_RGB2LAB)
        l, a, b = cv2.split(lab)
        clahe = cv2.createCLAHE(clipLimit=2.0, tileGridSize=(8,8))
        l = clahe.apply(l)
        lab = cv2.merge([l, a, b])
        img_array = cv2.cvtColor(lab, cv2.COLOR_LAB2RGB)

        return img_array

    def _fix_orientation(self, image: Image.Image) -> Image.Image:
        """Fix image orientation based on EXIF data."""
        try:
            exif = image._getexif()
            if exif:
                for tag, value in exif.items():
                    if ExifTags.TAGS.get(tag) == 'Orientation':
                        if value == 3:
                            image = image.rotate(180, expand=True)
                        elif value == 6:
                            image = image.rotate(270, expand=True)
                        elif value == 8:
                            image = image.rotate(90, expand=True)
                        break
        except (AttributeError, KeyError):
            pass
        return image

    def _resize_with_aspect(
        self,
        image: Image.Image,
        target_size: int
    ) -> Image.Image:
        """Resize image maintaining aspect ratio."""
        width, height = image.size
        aspect = width / height

        if width > height:
            new_width = target_size
            new_height = int(target_size / aspect)
        else:
            new_height = target_size
            new_width = int(target_size * aspect)

        # Ensure divisible by 8 for model compatibility
        new_width = (new_width // 8) * 8
        new_height = (new_height // 8) * 8

        return image.resize(
            (new_width, new_height),
            Image.Resampling.LANCZOS
        )
```

### 3.3 Edge Detection

```python
class EdgeDetector:
    """Multiple edge detection methods for different styles."""

    @staticmethod
    def canny_auto(
        image: np.ndarray,
        sigma: float = 0.33
    ) -> np.ndarray:
        """
        Canny edge detection with automatic threshold.

        Uses median-based threshold calculation for consistent results
        across different image types.
        """
        gray = cv2.cvtColor(image, cv2.COLOR_RGB2GRAY)
        median = np.median(gray)

        lower = int(max(0, (1.0 - sigma) * median))
        upper = int(min(255, (1.0 + sigma) * median))

        edges = cv2.Canny(gray, lower, upper)

        # Dilate slightly for cleaner lines
        kernel = np.ones((2, 2), np.uint8)
        edges = cv2.dilate(edges, kernel, iterations=1)

        return edges

    @staticmethod
    def hed_edges(image: np.ndarray) -> np.ndarray:
        """
        Holistically-Nested Edge Detection (HED).
        Produces softer, more artistic edges.
        Requires pre-trained HED model.
        """
        # Load HED model (cached)
        net = cv2.dnn.readNetFromCaffe(
            'models/hed/deploy.prototxt',
            'models/hed/hed_pretrained_bsds.caffemodel'
        )

        blob = cv2.dnn.blobFromImage(
            image,
            scalefactor=1.0,
            size=(image.shape[1], image.shape[0]),
            mean=(104.00698793, 116.66876762, 122.67891434),
            swapRB=False,
            crop=False
        )

        net.setInput(blob)
        hed = net.forward()

        hed = hed[0, 0]
        hed = (255 * hed).astype(np.uint8)

        return hed

    @staticmethod
    def adaptive_threshold(
        image: np.ndarray,
        block_size: int = 11,
        c: int = 2
    ) -> np.ndarray:
        """
        Adaptive thresholding for cartoon-style edges.
        Good for images with varying lighting.
        """
        gray = cv2.cvtColor(image, cv2.COLOR_RGB2GRAY)

        # Blur to reduce noise
        gray = cv2.medianBlur(gray, 5)

        edges = cv2.adaptiveThreshold(
            gray,
            255,
            cv2.ADAPTIVE_THRESH_GAUSSIAN_C,
            cv2.THRESH_BINARY,
            block_size,
            c
        )

        return edges
```

### 3.4 ControlNet Line Art Generation

```python
from diffusers import StableDiffusionControlNetPipeline, ControlNetModel
from diffusers.utils import load_image
import torch

class LineArtGenerator:
    """Generate line art using ControlNet."""

    # Style configurations
    STYLE_CONFIGS = {
        "simple": {
            "controlnet_conditioning_scale": 0.8,
            "guidance_scale": 7.5,
            "num_inference_steps": 20,
            "prompt": "simple line art, bold outlines, minimal detail, children's coloring book, clean lines, printable",
            "negative_prompt": "shading, gradient, complex patterns, filled areas, realistic, photograph",
        },
        "detailed": {
            "controlnet_conditioning_scale": 1.0,
            "guidance_scale": 9.0,
            "num_inference_steps": 30,
            "prompt": "detailed line art, intricate patterns, fine lines, adult coloring book, elaborate design, printable",
            "negative_prompt": "simple, basic, childish, blurry, low quality",
        },
        "cartoon": {
            "controlnet_conditioning_scale": 0.7,
            "guidance_scale": 8.0,
            "num_inference_steps": 25,
            "prompt": "cartoon style line art, comic book, animated style, clean bold outlines, coloring page",
            "negative_prompt": "realistic, photograph, complex shading, detailed texture",
        },
        "realistic": {
            "controlnet_conditioning_scale": 0.9,
            "guidance_scale": 8.5,
            "num_inference_steps": 28,
            "prompt": "pencil sketch, realistic line drawing, artistic sketch, hand-drawn style",
            "negative_prompt": "cartoon, anime, childish, digital art",
        },
        "pixel": {
            "controlnet_conditioning_scale": 0.6,
            "guidance_scale": 7.0,
            "num_inference_steps": 20,
            "prompt": "pixel art style, blocky outlines, retro game aesthetic, 8-bit style",
            "negative_prompt": "smooth, detailed, realistic, high resolution",
            "post_process": "pixelate",
        },
        "minimalist": {
            "controlnet_conditioning_scale": 0.5,
            "guidance_scale": 7.0,
            "num_inference_steps": 15,
            "prompt": "minimalist line art, simple shapes, abstract lines, modern design, single line",
            "negative_prompt": "detailed, complex, realistic, busy",
        },
        "manga": {
            "controlnet_conditioning_scale": 0.85,
            "guidance_scale": 8.0,
            "num_inference_steps": 25,
            "prompt": "manga style, anime line art, japanese comic, screentone ready, clean ink lines",
            "negative_prompt": "western style, realistic, colored, painted",
        },
        "zentangle": {
            "controlnet_conditioning_scale": 1.0,
            "guidance_scale": 9.5,
            "num_inference_steps": 35,
            "prompt": "zentangle pattern, intricate geometric designs, mandala style, meditative art",
            "negative_prompt": "simple, empty space, minimal, basic",
        },
        "watercolor": {
            "controlnet_conditioning_scale": 0.6,
            "guidance_scale": 7.5,
            "num_inference_steps": 25,
            "prompt": "watercolor outline style, soft flowing lines, artistic sketch, loose linework",
            "negative_prompt": "harsh lines, geometric, digital, rigid",
        },
        "blueprint": {
            "controlnet_conditioning_scale": 0.9,
            "guidance_scale": 8.0,
            "num_inference_steps": 25,
            "prompt": "technical drawing, blueprint style, architectural lines, precise outlines",
            "negative_prompt": "artistic, flowing, organic, imprecise",
        },
        "kids": {
            "controlnet_conditioning_scale": 0.6,
            "guidance_scale": 6.5,
            "num_inference_steps": 15,
            "prompt": "simple coloring page for children, thick bold lines, easy to color, cute style",
            "negative_prompt": "detailed, complex, adult, realistic, small lines",
        },
        "stained_glass": {
            "controlnet_conditioning_scale": 0.8,
            "guidance_scale": 8.5,
            "num_inference_steps": 28,
            "prompt": "stained glass style, segmented regions, clear borders, cathedral window design",
            "negative_prompt": "blended, smooth transitions, no borders",
        },
    }

    def __init__(self, model_manager: ModelManager):
        self.model_manager = model_manager
        self.preprocessor = ImagePreprocessor()
        self.edge_detector = EdgeDetector()

    async def generate(
        self,
        input_image: Image.Image,
        style: str,
        seed: int = None,
        progress_callback = None,
    ) -> Image.Image:
        """
        Generate line art from input image.

        Args:
            input_image: PIL Image to convert
            style: Style key from STYLE_CONFIGS
            seed: Random seed for reproducibility
            progress_callback: Async function to report progress

        Returns:
            Generated line art as PIL Image
        """
        config = self.STYLE_CONFIGS.get(style, self.STYLE_CONFIGS["simple"])

        # Report progress
        if progress_callback:
            await progress_callback(0.1, "Preprocessing image...")

        # Preprocess
        processed = self.preprocessor.process(input_image)

        if progress_callback:
            await progress_callback(0.2, "Detecting edges...")

        # Edge detection
        if style in ["manga", "cartoon"]:
            control_image = self.edge_detector.hed_edges(processed)
        else:
            control_image = self.edge_detector.canny_auto(processed)

        # Invert for ControlNet (white background, black lines)
        control_image = 255 - control_image
        control_image = Image.fromarray(control_image).convert("RGB")

        if progress_callback:
            await progress_callback(0.3, "Loading AI model...")

        # Load model
        pipe = self.model_manager.load_controlnet_lineart()

        if progress_callback:
            await progress_callback(0.4, "Generating line art...")

        # Set seed for reproducibility
        generator = None
        if seed is not None:
            generator = torch.Generator(device=pipe.device).manual_seed(seed)

        # Generate
        def step_callback(step, timestep, latents):
            if progress_callback:
                progress = 0.4 + (step / config["num_inference_steps"]) * 0.5
                asyncio.create_task(
                    progress_callback(progress, f"Generating... Step {step}")
                )

        output = pipe(
            prompt=config["prompt"],
            negative_prompt=config["negative_prompt"],
            image=control_image,
            num_inference_steps=config["num_inference_steps"],
            guidance_scale=config["guidance_scale"],
            controlnet_conditioning_scale=config["controlnet_conditioning_scale"],
            generator=generator,
            callback=step_callback,
            callback_steps=1,
        ).images[0]

        if progress_callback:
            await progress_callback(0.9, "Post-processing...")

        # Post-process
        output = self._post_process(output, style)

        if progress_callback:
            await progress_callback(1.0, "Complete!")

        return output

    def _post_process(self, image: Image.Image, style: str) -> Image.Image:
        """Apply post-processing based on style."""
        img_array = np.array(image)

        # Convert to grayscale
        gray = cv2.cvtColor(img_array, cv2.COLOR_RGB2GRAY)

        # Threshold to pure B&W
        _, binary = cv2.threshold(gray, 200, 255, cv2.THRESH_BINARY)

        # Remove small noise
        kernel = np.ones((2, 2), np.uint8)
        binary = cv2.morphologyEx(binary, cv2.MORPH_OPEN, kernel)

        # Sharpen lines
        sharpened = cv2.filter2D(binary, -1, np.array([
            [0, -1, 0],
            [-1, 5, -1],
            [0, -1, 0]
        ]))

        # Style-specific post-processing
        config = self.STYLE_CONFIGS.get(style, {})
        if config.get("post_process") == "pixelate":
            sharpened = self._pixelate(sharpened, block_size=8)

        return Image.fromarray(sharpened)

    def _pixelate(self, image: np.ndarray, block_size: int = 8) -> np.ndarray:
        """Pixelate image for pixel art style."""
        h, w = image.shape[:2]
        small = cv2.resize(
            image,
            (w // block_size, h // block_size),
            interpolation=cv2.INTER_NEAREST
        )
        return cv2.resize(
            small,
            (w, h),
            interpolation=cv2.INTER_NEAREST
        )
```

---

## 4. Text-to-LineArt Pipeline

### 4.1 Pipeline Flow

```python
class TextToLineArtGenerator:
    """Generate line art coloring pages from text prompts."""

    STYLE_ENHANCERS = {
        "simple": "simple bold outlines, children's coloring book style, easy to color",
        "detailed": "intricate line art, detailed patterns, adult coloring book",
        "cartoon": "cartoon style, comic book art, animated characters",
    }

    def __init__(self, model_manager: ModelManager):
        self.model_manager = model_manager

    async def generate(
        self,
        prompt: str,
        style: str = "detailed",
        complexity: str = "medium",
        seed: int = None,
        progress_callback = None,
    ) -> Image.Image:
        """
        Generate line art from text prompt.

        Args:
            prompt: User's description (e.g., "A dragon reading a book")
            style: Visual style (simple, detailed, cartoon)
            complexity: Level of detail (simple, medium, detailed)
            seed: Random seed
            progress_callback: Progress reporter

        Returns:
            Generated coloring page as PIL Image
        """
        if progress_callback:
            await progress_callback(0.1, "Preparing prompt...")

        # Build enhanced prompt
        enhanced_prompt = self._build_prompt(prompt, style, complexity)
        negative_prompt = self._build_negative_prompt(style)

        if progress_callback:
            await progress_callback(0.2, "Loading AI model...")

        # For text-to-image, we use SDXL then convert to line art
        pipe = self.model_manager.load_sdxl_pipeline()

        generator = None
        if seed:
            generator = torch.Generator(device=pipe.device).manual_seed(seed)

        if progress_callback:
            await progress_callback(0.3, "Generating base image...")

        # Step 1: Generate base image
        base_image = pipe(
            prompt=enhanced_prompt,
            negative_prompt=negative_prompt,
            num_inference_steps=30,
            guidance_scale=8.0,
            generator=generator,
            width=1024,
            height=1024,
        ).images[0]

        if progress_callback:
            await progress_callback(0.7, "Converting to line art...")

        # Step 2: Convert to line art using image pipeline
        line_art_generator = LineArtGenerator(self.model_manager)
        result = await line_art_generator.generate(
            base_image,
            style,
            seed,
            progress_callback=None  # Don't double-report
        )

        if progress_callback:
            await progress_callback(1.0, "Complete!")

        return result

    def _build_prompt(
        self,
        user_prompt: str,
        style: str,
        complexity: str
    ) -> str:
        """Build enhanced prompt for SDXL."""
        style_suffix = self.STYLE_ENHANCERS.get(style, "")

        complexity_map = {
            "simple": "simple shapes, minimal detail",
            "medium": "moderate detail, clear forms",
            "detailed": "highly detailed, intricate patterns"
        }
        complexity_suffix = complexity_map.get(complexity, "")

        return f"""
        {user_prompt},
        black and white line art, coloring book page,
        {style_suffix}, {complexity_suffix},
        clean white background, no shading, no gray tones,
        professional illustration, high quality
        """.strip()

    def _build_negative_prompt(self, style: str) -> str:
        """Build negative prompt to avoid unwanted elements."""
        return """
        colored, shading, gradient, gray, photograph, realistic photo,
        blurry, low quality, watermark, signature, text,
        filled areas, solid colors, messy lines
        """.strip()
```

---

## 5. Color-by-Number Pipeline

### 5.1 Implementation

```python
from sklearn.cluster import KMeans
import numpy as np
from PIL import Image, ImageDraw, ImageFont

class ColorByNumberGenerator:
    """Generate color-by-number pages from images."""

    def __init__(
        self,
        palette_size: int = 12,
        min_region_size: int = 100,
    ):
        self.palette_size = palette_size
        self.min_region_size = min_region_size

    async def generate(
        self,
        source_image: Image.Image,
        progress_callback = None,
    ) -> dict:
        """
        Generate color-by-number output.

        Returns:
            {
                "outline_image": PIL Image with numbered regions,
                "palette": List of colors with numbers,
                "palette_sheet": PIL Image color key
            }
        """
        if progress_callback:
            await progress_callback(0.1, "Analyzing colors...")

        # Step 1: Extract color palette
        colors = self._extract_palette(source_image)

        if progress_callback:
            await progress_callback(0.3, "Segmenting regions...")

        # Step 2: Quantize image to palette
        quantized = self._quantize_image(source_image, colors)

        if progress_callback:
            await progress_callback(0.5, "Creating regions...")

        # Step 3: Create numbered regions
        regions = self._create_regions(quantized, colors)

        if progress_callback:
            await progress_callback(0.7, "Drawing outlines...")

        # Step 4: Draw outline with numbers
        outline = self._draw_outline_with_numbers(
            regions,
            source_image.size
        )

        if progress_callback:
            await progress_callback(0.9, "Creating palette sheet...")

        # Step 5: Create color palette sheet
        palette_sheet = self._create_palette_sheet(colors)

        if progress_callback:
            await progress_callback(1.0, "Complete!")

        return {
            "outline_image": outline,
            "palette": colors,
            "palette_sheet": palette_sheet,
        }

    def _extract_palette(self, image: Image.Image) -> list:
        """Extract dominant colors using K-Means clustering."""
        # Resize for faster processing
        small = image.copy()
        small.thumbnail((200, 200))

        # Convert to numpy array
        pixels = np.array(small).reshape(-1, 3)

        # K-Means clustering
        kmeans = KMeans(
            n_clusters=self.palette_size,
            random_state=42,
            n_init=10
        )
        kmeans.fit(pixels)

        # Get colors and sort by brightness
        colors = kmeans.cluster_centers_.astype(int)
        colors = sorted(
            colors.tolist(),
            key=lambda c: 0.299*c[0] + 0.587*c[1] + 0.114*c[2]
        )

        return [
            {
                "number": i + 1,
                "rgb": tuple(c),
                "hex": f"#{c[0]:02x}{c[1]:02x}{c[2]:02x}"
            }
            for i, c in enumerate(colors)
        ]

    def _quantize_image(
        self,
        image: Image.Image,
        colors: list
    ) -> np.ndarray:
        """Map each pixel to nearest palette color."""
        pixels = np.array(image)
        palette = np.array([c["rgb"] for c in colors])

        # Reshape for distance calculation
        flat_pixels = pixels.reshape(-1, 3)

        # Calculate distances to each palette color
        distances = np.sqrt(
            ((flat_pixels[:, np.newaxis, :] - palette[np.newaxis, :, :]) ** 2)
            .sum(axis=2)
        )

        # Assign to nearest color (returns index)
        assignments = distances.argmin(axis=1)

        return assignments.reshape(image.size[1], image.size[0])

    def _create_regions(
        self,
        quantized: np.ndarray,
        colors: list
    ) -> list:
        """Create contiguous regions for each color."""
        from scipy import ndimage

        regions = []

        for i, color in enumerate(colors):
            # Create mask for this color
            mask = (quantized == i).astype(np.uint8)

            # Label connected components
            labeled, num_features = ndimage.label(mask)

            for region_id in range(1, num_features + 1):
                region_mask = (labeled == region_id)
                region_size = region_mask.sum()

                if region_size >= self.min_region_size:
                    # Find centroid for number placement
                    y_coords, x_coords = np.where(region_mask)
                    centroid = (
                        int(np.mean(x_coords)),
                        int(np.mean(y_coords))
                    )

                    regions.append({
                        "color_number": color["number"],
                        "mask": region_mask,
                        "centroid": centroid,
                        "size": region_size
                    })

        return regions

    def _draw_outline_with_numbers(
        self,
        regions: list,
        size: tuple
    ) -> Image.Image:
        """Draw outlines and place numbers."""
        # White background
        outline = Image.new("RGB", size, (255, 255, 255))
        draw = ImageDraw.Draw(outline)

        # Load font
        try:
            font = ImageFont.truetype("arial.ttf", 12)
        except:
            font = ImageFont.load_default()

        for region in regions:
            mask = region["mask"]

            # Find contours (edges of region)
            contours = self._find_contours(mask)

            # Draw contours
            for contour in contours:
                if len(contour) > 2:
                    draw.polygon(contour, outline=(0, 0, 0), width=1)

            # Draw number at centroid
            cx, cy = region["centroid"]
            number = str(region["color_number"])
            draw.text(
                (cx, cy),
                number,
                fill=(100, 100, 100),
                font=font,
                anchor="mm"
            )

        return outline

    def _find_contours(self, mask: np.ndarray) -> list:
        """Find contour points of a binary mask."""
        import cv2

        contours, _ = cv2.findContours(
            mask.astype(np.uint8),
            cv2.RETR_EXTERNAL,
            cv2.CHAIN_APPROX_SIMPLE
        )

        result = []
        for contour in contours:
            points = [(int(p[0][0]), int(p[0][1])) for p in contour]
            result.append(points)

        return result

    def _create_palette_sheet(
        self,
        colors: list,
        swatch_size: int = 60
    ) -> Image.Image:
        """Create a color palette reference sheet."""
        cols = 4
        rows = (len(colors) + cols - 1) // cols
        padding = 10

        width = cols * (swatch_size + padding) + padding
        height = rows * (swatch_size + padding) + padding

        sheet = Image.new("RGB", (width, height), (255, 255, 255))
        draw = ImageDraw.Draw(sheet)

        try:
            font = ImageFont.truetype("arial.ttf", 20)
        except:
            font = ImageFont.load_default()

        for i, color in enumerate(colors):
            row = i // cols
            col = i % cols

            x = padding + col * (swatch_size + padding)
            y = padding + row * (swatch_size + padding)

            # Draw color swatch
            draw.rectangle(
                [x, y, x + swatch_size, y + swatch_size],
                fill=color["rgb"],
                outline=(0, 0, 0)
            )

            # Draw number
            draw.text(
                (x + swatch_size // 2, y + swatch_size // 2),
                str(color["number"]),
                fill=(255, 255, 255) if sum(color["rgb"]) < 400 else (0, 0, 0),
                font=font,
                anchor="mm"
            )

        return sheet
```

---

## 6. Hardware Requirements

### 6.1 Minimum Requirements

| Component | Minimum | Recommended |
|-----------|---------|-------------|
| GPU | NVIDIA RTX 3060 (8GB) | NVIDIA RTX 4080 (16GB) |
| GPU VRAM | 8 GB | 16 GB |
| System RAM | 16 GB | 32 GB |
| Storage | 50 GB SSD | 100 GB NVMe |
| CPU | 8 cores | 16 cores |

### 6.2 Cloud Instance Recommendations

| Provider | Instance Type | Cost/Hour | Suitable For |
|----------|---------------|-----------|--------------|
| AWS | g4dn.xlarge | ~$0.53 | Development, Low traffic |
| AWS | g5.xlarge | ~$1.01 | Production |
| GCP | n1-standard-8 + T4 | ~$0.50 | Development |
| GCP | a2-highgpu-1g | ~$3.67 | Production |
| Runpod | RTX 3090 | ~$0.44 | Cost-effective |
| Runpod | RTX 4090 | ~$0.74 | High performance |

### 6.3 Memory Management

```python
# VRAM allocation strategy

MODEL_VRAM_REQUIREMENTS = {
    "stable_diffusion_v15": 4.0,  # GB
    "sdxl_base": 6.5,             # GB
    "controlnet": 1.5,            # GB (per model)
    "esrgan": 0.8,                # GB
}

def estimate_vram_usage(models_loaded: list) -> float:
    """Estimate total VRAM usage."""
    total = sum(MODEL_VRAM_REQUIREMENTS.get(m, 0) for m in models_loaded)
    total += 1.0  # Overhead for inference
    return total

# Example: ControlNet pipeline
# stable_diffusion_v15 (4.0) + controlnet (1.5) + overhead (1.0) = 6.5 GB
```

---

## 7. Performance Optimization

### 7.1 Model Optimization Techniques

```python
# 1. Half precision (FP16)
pipe = StableDiffusionControlNetPipeline.from_pretrained(
    model_id,
    torch_dtype=torch.float16,  # Half precision
)

# 2. Attention slicing (for low VRAM)
pipe.enable_attention_slicing()

# 3. xFormers memory efficient attention
pipe.enable_xformers_memory_efficient_attention()

# 4. CPU offloading
pipe.enable_model_cpu_offload()

# 5. Sequential CPU offloading (aggressive)
pipe.enable_sequential_cpu_offload()

# 6. Channels-last memory format
pipe.unet.to(memory_format=torch.channels_last)

# 7. Compilation (PyTorch 2.0+)
pipe.unet = torch.compile(pipe.unet, mode="reduce-overhead")
```

### 7.2 Batch Processing

```python
async def process_batch(
    jobs: list[ImageJob],
    max_batch_size: int = 4,
) -> list:
    """
    Process multiple jobs efficiently by batching.
    Reduces model loading overhead.
    """
    results = []

    # Group jobs by style (same ControlNet parameters)
    style_groups = defaultdict(list)
    for job in jobs:
        style_groups[job.style].append(job)

    for style, style_jobs in style_groups.items():
        # Process in batches
        for i in range(0, len(style_jobs), max_batch_size):
            batch = style_jobs[i:i + max_batch_size]

            # Batch inference
            batch_results = await generate_batch(batch)
            results.extend(batch_results)

    return results
```

### 7.3 Caching Strategy

```python
from functools import lru_cache
import hashlib

@lru_cache(maxsize=100)
def get_preprocessed_image(image_hash: str) -> np.ndarray:
    """Cache preprocessed images."""
    # Retrieved from Redis/disk based on hash
    pass

def compute_image_hash(image: Image.Image) -> str:
    """Compute hash for caching."""
    return hashlib.md5(image.tobytes()).hexdigest()
```

---

## 8. Content Moderation

### 8.1 Input Validation

```python
from transformers import CLIPProcessor, CLIPModel

class ContentModerator:
    """NSFW and inappropriate content detection."""

    NSFW_THRESHOLD = 0.85
    BLOCKED_CONCEPTS = [
        "explicit",
        "violence",
        "gore",
        "hate symbols",
    ]

    def __init__(self):
        self.clip_model = CLIPModel.from_pretrained(
            "openai/clip-vit-base-patch32"
        )
        self.clip_processor = CLIPProcessor.from_pretrained(
            "openai/clip-vit-base-patch32"
        )

    def check_image(self, image: Image.Image) -> dict:
        """Check image for inappropriate content."""
        # Prepare inputs
        inputs = self.clip_processor(
            text=self.BLOCKED_CONCEPTS + ["safe", "appropriate"],
            images=image,
            return_tensors="pt",
            padding=True
        )

        # Get similarity scores
        outputs = self.clip_model(**inputs)
        logits = outputs.logits_per_image.softmax(dim=1)

        # Check against blocked concepts
        for i, concept in enumerate(self.BLOCKED_CONCEPTS):
            if logits[0][i] > self.NSFW_THRESHOLD:
                return {
                    "safe": False,
                    "reason": f"Detected: {concept}",
                    "confidence": float(logits[0][i])
                }

        return {"safe": True}

    def check_prompt(self, prompt: str) -> dict:
        """Check text prompt for inappropriate content."""
        prompt_lower = prompt.lower()

        blocked_words = [
            "nude", "naked", "explicit", "nsfw",
            "violence", "gore", "kill", "murder",
            # Add more as needed
        ]

        for word in blocked_words:
            if word in prompt_lower:
                return {
                    "safe": False,
                    "reason": f"Blocked term detected: {word}"
                }

        return {"safe": True}
```

---

## 9. Error Handling

### 9.1 Common Errors and Recovery

| Error | Cause | Recovery Strategy |
|-------|-------|-------------------|
| CUDA OOM | Not enough VRAM | Reduce batch size, enable CPU offload |
| Model load failure | Corrupted weights | Re-download model, use backup |
| Generation timeout | Stuck in inference | Kill and retry with different seed |
| Invalid output | Model hallucination | Regenerate with different parameters |
| Content blocked | NSFW detected | Notify user, refund credits |

### 9.2 Retry Logic

```python
from tenacity import (
    retry,
    stop_after_attempt,
    wait_exponential,
    retry_if_exception_type
)

@retry(
    stop=stop_after_attempt(3),
    wait=wait_exponential(multiplier=1, min=4, max=10),
    retry=retry_if_exception_type((RuntimeError, torch.cuda.OutOfMemoryError))
)
async def generate_with_retry(
    generator: LineArtGenerator,
    image: Image.Image,
    style: str,
) -> Image.Image:
    """Generate with automatic retry on failure."""
    try:
        return await generator.generate(image, style)
    except torch.cuda.OutOfMemoryError:
        # Clear cache and retry
        torch.cuda.empty_cache()
        raise
```

---

## 10. Monitoring & Metrics

### 10.1 Key Metrics to Track

```python
# Prometheus metrics

from prometheus_client import Counter, Histogram, Gauge

# Job metrics
generation_requests = Counter(
    'generation_requests_total',
    'Total generation requests',
    ['style', 'source_type']
)

generation_duration = Histogram(
    'generation_duration_seconds',
    'Time spent generating images',
    ['style'],
    buckets=[5, 10, 15, 20, 30, 45, 60, 90, 120]
)

generation_failures = Counter(
    'generation_failures_total',
    'Failed generations',
    ['style', 'error_type']
)

# Resource metrics
gpu_memory_usage = Gauge(
    'gpu_memory_usage_bytes',
    'GPU memory usage'
)

queue_depth = Gauge(
    'generation_queue_depth',
    'Number of jobs in queue'
)

# Quality metrics
user_regenerations = Counter(
    'user_regenerations_total',
    'Times users regenerated (indicates dissatisfaction)',
    ['style']
)
```
