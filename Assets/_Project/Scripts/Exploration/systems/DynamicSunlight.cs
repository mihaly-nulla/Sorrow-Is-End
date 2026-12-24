using UnityEngine;

[RequireComponent(typeof(Light))]
public class DynamicSunlight : MonoBehaviour
{
    public Transform sunTransform;

    public Camera mainCamera;

    void Start()
    {
        // Se a câmera não foi definida, tenta encontrar a principal
        if (mainCamera == null)
        {
            mainCamera = Camera.main;
        }

        if (GetComponent<Light>().type != LightType.Directional)
        {
            Debug.LogWarning("Este script deve ser usado em uma Luz Direcional!");
        }
    }

    void LateUpdate()
    {
        // Usamos LateUpdate para garantir que a câmera já se moveu neste frame.
        if (sunTransform == null || mainCamera == null)
        {
            if (sunTransform == null) Debug.LogWarning("DynamicSunlight: Referência do Sol está faltando!");
            if (mainCamera == null) Debug.LogWarning("DynamicSunlight: Referência da Câmera está faltando!");
            return;
        }

        // 1. Calcula a direção DA CÂMERA para O SOL
        Vector3 directionToSun = (sunTransform.position - mainCamera.transform.position).normalized;

        // 2. Define a rotação da luz direcional para que ela "aponte" nessa direção
        transform.rotation = Quaternion.LookRotation(-directionToSun);
    }
}