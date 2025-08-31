using UnityEngine;
using UnityEngine.Rendering.Universal;

public class UIRendererFeature : ScriptableRendererFeature
{
    private UIRenderPass uiRenderPass;

    public override void Create()
    {
        uiRenderPass = new UIRenderPass();
        uiRenderPass.renderPassEvent = RenderPassEvent.AfterRenderingPostProcessing; // Ou o ponto que você precisar
    }

    public override void AddRenderPasses(ScriptableRenderer renderer, ref RenderingData renderingData)
    {
        renderer.EnqueuePass(uiRenderPass);
    }
}