using UnityEngine;
using UnityEngine.Rendering;
using UnityEngine.Rendering.RenderGraphModule;
using UnityEngine.Rendering.Universal;

public class UIRenderPass : ScriptableRenderPass
{
    private static readonly ShaderTagId shaderTag = new ShaderTagId("SRPDefaultUnlit");
    private readonly FilteringSettings filteringSettings;

    private class PassData
    {
        internal RendererListHandle objectRendererList;
    }

    public UIRenderPass()
    {
        var layerMask = LayerMask.GetMask("UI_WorldSpace");
        // Para UI em World Space, normalmente transparente:
        filteringSettings = new FilteringSettings(RenderQueueRange.transparent, layerMask);
    }

    public override void RecordRenderGraph(RenderGraph renderGraph, ContextContainer frameData)
    {
        // Pega os dados corretos do ContextContainer (todos herdam de ContextItem)
        UniversalRenderingData renderingData = frameData.Get<UniversalRenderingData>();
        UniversalCameraData cameraData = frameData.Get<UniversalCameraData>();
        UniversalLightData lightData = frameData.Get<UniversalLightData>();

        // Sorting típico para transparentes; use defaultOpaqueSortFlags se for opaco
        //var sortFlags = cameraData.defaultTransparentSortFlags;

        // *** Assinatura correta (5 args) ***
        var drawingSettings = RenderingUtils.CreateDrawingSettings(
            shaderTag,
            renderingData,
            cameraData,
            lightData,
            SortingCriteria.CommonTransparent
        );

        var rendererListParams = new RendererListParams(
            renderingData.cullResults,
            drawingSettings,
            filteringSettings
        );

        var uiRendererList = renderGraph.CreateRendererList(rendererListParams);

        using (var builder = renderGraph.AddRasterRenderPass<PassData>("Draw UI World Space Pass", out var passData))
        {
            passData.objectRendererList = uiRendererList;

            // Informe ao RG qual render target usar (cor/profundidade da câmera ativa)
            var resources = frameData.Get<UniversalResourceData>();
            builder.UseRendererList(passData.objectRendererList);
            builder.SetRenderAttachment(resources.activeColorTexture, 0);
            builder.SetRenderAttachmentDepth(resources.activeDepthTexture, AccessFlags.Write);

            builder.SetRenderFunc((PassData data, RasterGraphContext context) =>
            {
                context.cmd.DrawRendererList(data.objectRendererList);
            });
        }
    }
}
