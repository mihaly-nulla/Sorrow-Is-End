using UnityEngine;
using System.Collections.Generic;

public class MultilineSplit : MonoBehaviour
{
    [TextArea(5, 10)]
    public string largeText;

    private List<string> paragraphs;

    void Awake()
    {
        if (!string.IsNullOrEmpty(largeText))
        {
            // O caractere '|' e o caractere de quebra de linha ('\n')
            // são usados como delimitadores. Isso garante que a divisão
            // funcione mesmo se houver quebras de linha entre os parágrafos.
            string[] rawParagraphs = largeText.Split(new string[] { "|" }, System.StringSplitOptions.RemoveEmptyEntries);

            paragraphs = new List<string>(rawParagraphs);

            // Opcional: Adicionar um log para ver os resultados
            Debug.Log("Texto dividido em " + paragraphs.Count + " parágrafos.");
            for (int i = 0; i < paragraphs.Count; i++)
            {
                Debug.Log("Parágrafo " + (i + 1) + ":\n" + paragraphs[i].Trim());
            }
        }
    }

    public List<string> GetParagraphs()
    {
        return paragraphs;
    }
}