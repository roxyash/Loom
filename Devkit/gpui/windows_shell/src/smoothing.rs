use windows::{
    Win32::Graphics::DirectWrite::{
        DWRITE_FACTORY_TYPE_SHARED, DWRITE_PIXEL_GEOMETRY_BGR, DWriteCreateFactory, IDWriteFactory, IDWriteRenderingParams1,
    },
    core::{Interface, Result},
};

#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Smoothing {
    pub gamma: f32,
    pub grayscale_contrast: f32,
    pub contrast: f32,
    pub is_bgr: bool,
}

impl Smoothing {
    pub fn of_the_system() -> Result<Self> {
        unsafe {
            let factory: IDWriteFactory = DWriteCreateFactory(DWRITE_FACTORY_TYPE_SHARED)?;
            let params: IDWriteRenderingParams1 = factory.CreateRenderingParams()?.cast()?;
            Ok(Self {
                gamma: params.GetGamma(),
                grayscale_contrast: params.GetGrayscaleEnhancedContrast(),
                contrast: params.GetEnhancedContrast(),
                is_bgr: params.GetPixelGeometry() == DWRITE_PIXEL_GEOMETRY_BGR,
            })
        }
    }
}
