using Genesis.Factory.Tools;
using Genesis.Speech.CommunicationModule;
using System;
using System.IO;
using UnityEngine;

public enum SaveDataType
{
    Character = 0,
    Race = 1,
    Environment = 2
}

public class DatabaseCreator : MonoBehaviour, IFileStorage
{
    public string Load(int type, string fileName)
    {
        try
        {
            string folderPath = GetPathForType((SaveDataType)type);
            string fullPath = Path.Combine(folderPath, fileName + ".json");

            if (File.Exists(fullPath))
            {
                return File.ReadAllText(fullPath);
            }
            else
            {
                Debug.LogWarning($"Arquivo '{fileName}' não encontrado no diretório '{folderPath}'.");
                return null;
            }
        }
        catch (Exception e)
        {
            Debug.LogError($"Erro ao carregar o arquivo '{fileName}': {e.Message}");
            return null;
        }
    }

    public void Save(int type, string fileName, string content)
    {
        try
        {
            string folderPath = GetPathForType((SaveDataType)type);
            string fullPath = Path.Combine(folderPath, fileName + ".json");
            File.WriteAllText(fullPath, content);
        }
        catch (Exception e)
        {
            Debug.LogError($"Erro ao salvar o arquivo '{fileName}': {e.Message}");
        }
    }


    [Header("Diretórios de Salvamento (Relativos)")]
    [SerializeField] private string characterSaveDirectory = "database/characters";
    [SerializeField] private string raceSaveDirectory = "database/universe/races";
    [SerializeField] private string environmentSaveDirectory = "database/universe/environments";

    // Variáveis para guardar os caminhos completos
    private string _charactersFullPath;
    private string _racesFullPath;
    private string _environmentsFullPath;

    public void Awake()
    {
        // Constrói os caminhos completos usando a pasta segura da Unity como raiz.
        _charactersFullPath = Path.Combine(Application.persistentDataPath, characterSaveDirectory);
        _racesFullPath = Path.Combine(Application.persistentDataPath, raceSaveDirectory);
        _environmentsFullPath = Path.Combine(Application.persistentDataPath, environmentSaveDirectory);

        // Cria os diretórios se eles não existirem.
        Directory.CreateDirectory(_charactersFullPath);
        Directory.CreateDirectory(_racesFullPath);
        Directory.CreateDirectory(_environmentsFullPath);

        // Debug.Log é o Console.WriteLine da Unity.
        Debug.Log($"Diretórios de salvamento prontos. Raiz: {Application.persistentDataPath}");
    }

    private string GetPathForType(SaveDataType type)
    {
        switch (type)
        {
            case SaveDataType.Character: return _charactersFullPath;
            case SaveDataType.Race: return _racesFullPath;
            case SaveDataType.Environment: return _environmentsFullPath;
            default:
                // Lança um erro se um tipo desconhecido for passado, o que ajuda a encontrar bugs.
                throw new ArgumentOutOfRangeException(nameof(type), $"Tipo de dado para salvamento não reconhecido: {type}");
        }
    }

    private void PerformInitialSaveTest()
    {
        Debug.Log("Executando teste de salvamento inicial em todos os diretórios...");

        // Adicionar a data e hora torna fácil verificar se o arquivo foi atualizado.
        string testContent = "HelloWorld - Test file created on " + DateTime.Now.ToString();

        try
        {
            // Tenta salvar um arquivo de teste em cada um dos diretórios.
            Save((int)SaveDataType.Character, "_initialization_test.txt", testContent);
            Save((int)SaveDataType.Race, "_initialization_test.txt", testContent);
            Save((int)SaveDataType.Environment, "_initialization_test.txt", testContent);

            Debug.Log("Teste de salvamento inicial concluído com sucesso!");
        }
        catch (Exception e)
        {
            Debug.LogError($"O teste de salvamento inicial falhou! Erro: {e.Message}");
        }
    }

    // Update is called once per frame
    void Update()
    {
        
    }
}
