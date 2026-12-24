using UnityEngine;
using System.Collections.Generic;

public static class MultilineSplit
{

    public static List<string> GetParagraphs(string largeText)
    {
        if (!string.IsNullOrEmpty(largeText))
        {
            string[] rawParagraphs = largeText.Split(new string[] { "|" }, System.StringSplitOptions.RemoveEmptyEntries);

            var paragraphs = new List<string>(rawParagraphs);

            return paragraphs;
        }

        return null;
    }
}