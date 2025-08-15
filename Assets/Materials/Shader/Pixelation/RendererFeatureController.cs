using System.Collections.Generic;
using System.Reflection; // Namespace necessário para usar Reflection
using UnityEngine;
using UnityEngine.InputSystem;
using UnityEngine.Rendering.Universal;
using UnityEngine.Rendering;
public class RendererFeatureController : MonoBehaviour
{
    [Header("Configuração")]
    [Tooltip("Arraste seu asset de Input Actions aqui.")]
    public InputActionAsset inputActions;

    [Tooltip("O nome da classe da sua Full Screen Pass Renderer Feature.")]
    public string featureName;

    private InputAction toggleAction;
    private ScriptableRendererFeature featureToToggle;
    private bool isFeatureActive = true;

    void Awake()
    {
        FindRendererFeature();

        // Configura a Ação de Input
        if (inputActions != null)
        {
            toggleAction = inputActions.FindActionMap("Debug").FindAction("ToggleEffect");
        }
    }

    private void OnEnable()
    {
        if (toggleAction != null)
        {
            toggleAction.performed += OnTogglePerformed;
            toggleAction.Enable();
        }
    }

    private void OnDisable()
    {
        if (toggleAction != null)
        {
            toggleAction.performed -= OnTogglePerformed;
            toggleAction.Disable();
        }
    }

    private void OnTogglePerformed(InputAction.CallbackContext context)
    {
        if (featureToToggle != null)
        {
            isFeatureActive = !isFeatureActive;
            featureToToggle.SetActive(isFeatureActive);
            Debug.Log($"Renderer Feature '{featureName}' foi setado para: {isFeatureActive}");
        }
        else
        {
            Debug.LogWarning($"Não foi possível encontrar a Renderer Feature com o nome '{featureName}'. Verifique o nome e se ela está no seu URP Renderer Asset.");
        }
    }

    // ======================================================================================
    // MÉTODO ATUALIZADO USANDO REFLECTION
    // ======================================================================================
    private void FindRendererFeature()
    {
        var pipelineAsset = (UniversalRenderPipelineAsset)GraphicsSettings.currentRenderPipeline;
        if (pipelineAsset == null) return;

        // Usamos Reflection para acessar a lista de "renderer data" que não é pública
        FieldInfo rendererDataListField = typeof(UniversalRenderPipelineAsset).GetField("m_RendererDataList", BindingFlags.NonPublic | BindingFlags.Instance);
        if (rendererDataListField == null)
        {
            Debug.LogError("Não foi possível encontrar 'm_RendererDataList' no UniversalRenderPipelineAsset. A API da Unity pode ter mudado.");
            return;
        }

        var rendererDataList = (ScriptableRendererData[])rendererDataListField.GetValue(pipelineAsset);
        if (rendererDataList == null || rendererDataList.Length == 0) return;

        // Assumimos que estamos usando o primeiro "renderer data" da lista
        var rendererData = rendererDataList[0];

        // Agora, usamos Reflection novamente para acessar a lista de "features" dentro do "renderer data"
        FieldInfo rendererFeaturesField = typeof(ScriptableRendererData).GetField("m_RendererFeatures", BindingFlags.NonPublic | BindingFlags.Instance);
        if (rendererFeaturesField == null)
        {
            Debug.LogError("Não foi possível encontrar 'm_RendererFeatures' no ScriptableRendererData. A API da Unity pode ter mudado.");
            return;
        }

        var features = (List<ScriptableRendererFeature>)rendererFeaturesField.GetValue(rendererData);

        // O resto do código para encontrar a feature pelo nome é o mesmo
        foreach (var feature in features)
        {
            if (feature.GetType().Name == featureName)
            {
                featureToToggle = feature;
                isFeatureActive = feature.isActive;
                Debug.Log($"Renderer Feature '{featureName}' encontrada e pronta para ser controlada.");
                break;
            }
        }
    }
}