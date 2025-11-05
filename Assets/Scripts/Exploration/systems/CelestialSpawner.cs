using UnityEngine;

public class CelestialSpawner : MonoBehaviour
{
    // Esta é a lista de emoções, que são os nomes dos nós filhos
    public string[] emotionFolders = { "A", "C", "E", "F", "T" };

    public void Awake()
    {
        this.transform.localScale = Vector3.one;
    }

    /// <summary>
    /// Ativa um prefab aleatório da pasta de emoção especificada.
    /// </summary>
    /// <param name="emotionToLoad">A letra da emoção (ex: "A").</param>
    public CelestialData LoadCelestialVariant(string emotionToLoad)
    {
        // Encontra o nó filho (pasta de emoção)
        Transform emotionNode = transform.Find(emotionToLoad);

        if (emotionNode == null)
        {
            Debug.LogError($"Nó '{emotionToLoad}' não encontrado como filho de '{gameObject.name}'. Verifique a hierarquia.");
            return null;
        }

        // Pega todos os prefabs de variante do nó de emoção
        Transform[] variants = new Transform[emotionNode.childCount];
        for (int i = 0; i < emotionNode.childCount; i++)
        {
            variants[i] = emotionNode.GetChild(i);
        }

        if (variants.Length > 0)
        {
            // Escolhe um prefab aleatoriamente e o ativa
            int randomIndex = Random.Range(0, variants.Length);
            variants[randomIndex].gameObject.SetActive(true);

            Debug.Log($"Variante '{variants[randomIndex].name}' da emoção '{emotionToLoad}' ativada com sucesso.");
            //return variants[randomIndex].GetComponent<CelestialData>();
            return variants[1].GetComponent<CelestialData>();
        }
        else
        {
            Debug.LogError($"Nenhuma variante encontrada no nó '{emotionNode.name}'.");
            return null; 
        }
    }
}