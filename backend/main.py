from fastapi import FastAPI, HTTPException, UploadFile, File, Form
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
from typing import Optional
from PIL import Image
import io

from ai_engine import get_ai_engine, AIEngine

app = FastAPI(title="SketchToImage API")

# Configure CORS for Flutter frontend
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # Adjust this in production
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

class GenerationRequest(BaseModel):
    sketch_base64: str
    prompt: str
    negative_prompt: Optional[str] = "ugly, bad anatomy, bad proportions, worst quality, low quality"

class GenerationResponse(BaseModel):
    generated_image_base64: str

@app.on_event("startup")
async def startup_event():
    # Pre-load the AI models on startup
    print("Pre-loading AI Models...")
    try:
        get_ai_engine()
    except Exception as e:
        print(f"Error loading models on startup: {e}")
        # Note: We don't fail the startup here to allow the health check to pass,
        # but the first request will fail or retry.

@app.get("/health")
async def health_check():
    return {"status": "ok", "message": "SketchToImage backend is running"}

@app.post("/generate", response_model=GenerationResponse)
async def generate_image(request: GenerationRequest):
    try:
        engine = get_ai_engine()
        
        # Decode the incoming base64 sketch
        sketch_image = AIEngine.decode_image_base64(request.sketch_base64)
        
        # Generate the realistic image
        generated_image = engine.process_sketch(
            sketch_image=sketch_image,
            prompt=request.prompt,
            negative_prompt=request.negative_prompt
        )
        
        # Encode back to base64 for response
        result_base64 = AIEngine.encode_image_base64(generated_image)
        
        # Create base64 string compatible with web/flutter standard
        result_base64_uri = f"data:image/png;base64,{result_base64}"
        
        return GenerationResponse(generated_image_base64=result_base64_uri)
    
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Image generation failed: {str(e)}")

# Also providing an endpoint that takes multipart form data (often easier for mobile file uploads)
@app.post("/generate-form")
async def generate_image_form(
    sketch: UploadFile = File(...),
    prompt: str = Form(...),
    negative_prompt: Optional[str] = Form("ugly, bad anatomy, bad proportions, worst quality, low quality")
):
    try:
        engine = get_ai_engine()
        
        # Read the file
        contents = await sketch.read()
        sketch_image = Image.open(io.BytesIO(contents))
        
        # Generate
        generated_image = engine.process_sketch(
            sketch_image=sketch_image,
            prompt=prompt,
            negative_prompt=negative_prompt
        )
        
        result_base64 = AIEngine.encode_image_base64(generated_image)
        result_base64_uri = f"data:image/png;base64,{result_base64}"
        
        return {"generated_image_base64": result_base64_uri}
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Image generation failed: {str(e)}")

if __name__ == "__main__":
    import uvicorn
    uvicorn.run("main:app", host="0.0.0.0", port=7860, reload=True)
