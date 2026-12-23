/*
 * KESTREL: the FreeType modules compiled into Kestrel's ImGui library. FreeType includes
 * <freetype/config/ftmodule.h>, and the build finds this one before FreeType's own, which lists every module.
 * Kestrel's fonts are TrueType: the TrueType driver and the SFNT tables it reads, PostScript glyph names, the
 * auto-hinter, and the anti-aliasing rasteriser.
 */
FT_USE_MODULE( FT_Module_Class, autofit_module_class )
FT_USE_MODULE( FT_Driver_ClassRec, tt_driver_class )
FT_USE_MODULE( FT_Module_Class, psnames_module_class )
FT_USE_MODULE( FT_Module_Class, sfnt_module_class )
FT_USE_MODULE( FT_Renderer_Class, ft_smooth_renderer_class )
