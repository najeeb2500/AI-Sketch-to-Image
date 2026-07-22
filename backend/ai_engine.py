import base64
import io
import os
import torch
from PIL import Image, ImageOps
from diffusers import StableDiffusionControlNetPipeline, ControlNetModel, UniPCMultistepScheduler, AutoencoderKL
from diffusers.utils import load_image

class AIEngine:
    def __init__(self):
        self.device = "cuda" if torch.cuda.is_available() else "cpu"
        self.pipeline = None
        self._initialize_pipeline()

    def _initialize_pipeline(self):
        """Loads the ControlNet model and Stable Diffusion pipeline."""
        print(f"Initializing AI Engine on device: {self.device}")
        
        # Load the ControlNet model for scribble/sketches
        controlnet = ControlNetModel.from_pretrained(
            "lllyasviel/sd-controlnet-scribble", 
            torch_dtype=torch.float16 if self.device == "cuda" else torch.float32
        )

        #load vae
        vae = AutoencoderKL.from_pretrained(
    "stabilityai/sd-vae-ft-mse",
    torch_dtype=torch.float16 if self.device == "cuda" else torch.float32
)

        # Load the Stable Diffusion pipeline
        self.pipeline = StableDiffusionControlNetPipeline.from_pretrained(
            "SG161222/Realistic_Vision_V5.1_noVAE", 
            controlnet=controlnet, 
            vae=vae,
            torch_dtype=torch.float16 if self.device == "cuda" else torch.float32,
            safety_checker=None # Disabling for ease of use in local testing
        )
        
        # Optimize scheduler for faster inference
        self.pipeline.scheduler = UniPCMultistepScheduler.from_config(self.pipeline.scheduler.config)
        
        if self.device == "cuda":
            self.pipeline.enable_model_cpu_offload() # memory optimization
        else:
            self.pipeline.to(self.device)

        print("AI Engine initialized successfully.")

    def process_sketch(self, sketch_image: Image.Image, prompt: str, negative_prompt: str = "") -> Image.Image:
        """
        Generates a realistic image based on the provided sketch and prompt.
        """
        # Handle RGBA transparent backgrounds properly
        if sketch_image.mode == "RGBA":
            # Create a white background
            background = Image.new("RGBA", sketch_image.size, (255, 255, 255, 255))
            # Paste the sketch on the white background using its own alpha channel
            sketch_image = Image.alpha_composite(background, sketch_image).convert("RGB")
        else:
            sketch_image = sketch_image.convert("RGB")
            
        # ControlNet scribble expects white strokes on a black background.
        # Frontends typically send black strokes on a white background, so we invert it.
        sketch_image = ImageOps.invert(sketch_image)
        
        # Resize image for optimal Stable Diffusion processing (typically 512x512)
        sketch_image = sketch_image.resize((512, 512))

        print(f"Generating image for prompt: '{prompt}'...")
        
        # Generate the image
        output = self.pipeline(
            prompt=prompt,
            image=sketch_image,
            negative_prompt=negative_prompt,
            num_inference_steps=40,
            guidance_scale=8.0,
            controlnet_conditioning_scale=0.8,
        ).images[0]
        
        return output

    @staticmethod
    def encode_image_base64(image: Image.Image) -> str:
        """Encodes a PIL image to base64 string."""
        buffered = io.BytesIO()
        image.save(buffered, format="PNG")
        img_str = base64.b64encode(buffered.getvalue()).decode("utf-8")
        return img_str

    @staticmethod
    def decode_image_base64(base64_string: str) -> Image.Image:
        """Decodes a base64 string to a PIL image."""
        # Strip data URI scheme if present
        if "base64," in base64_string:
            base64_string = base64_string.split("base64,")[1]
            
        img_data = base64.b64decode(base64_string)
        img = Image.open(io.BytesIO(img_data))
        return img

# Initialize a global instance (singleton pattern for the app)
ai_engine = None

def get_ai_engine():
    global ai_engine
    if ai_engine is None:
        ai_engine = AIEngine()
    return ai_engine
