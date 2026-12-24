using System.Collections.Generic;
using UnityEngine;

public class SolarSystemLoader : MonoBehaviour
{
    // Dicionário para armazenar os prefabs carregados
    public Dictionary<string, GameObject> LoadedPrefabs { get; private set; }

    public string[] planetNames;
    public string[] emotionFolders = { "A", "T", "C", "E", "F" };
    private string BasePath = "Celestials/";

    private void Awake()
    {
        LoadedPrefabs = new Dictionary<string, GameObject>();
        PreloadAllPrefabs();
    }

    private void PreloadAllPrefabs()
    {
        foreach (string planetName in planetNames)
        {
            foreach (string emotion in emotionFolders)
            {
                string path = BasePath + planetName + "/" + emotion;
                GameObject[] prefabs = Resources.LoadAll<GameObject>(path);

                if (prefabs.Length > 0)
                {
                    for (int i = 0; i < prefabs.Length; i++)
                    {
                        string key = $"{planetName}_{emotion}_{i}";
                        LoadedPrefabs.Add(key, prefabs[i]);

                    }
                }
            }
        }
        Debug.Log($"Total de {LoadedPrefabs.Count} prefabs carregados na memória.");
    }
}