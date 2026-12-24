using UnityEngine;

public class CelestialRandomizer : MonoBehaviour
{
    public enum TargetEnum { A, C, E, F, T }

    private GameObject lastActivatedObject = null;

    // Start is called once before the first execution of Update after the MonoBehaviour is created
    void Start()
    {
        ActivateRandomChild();
    }

    // Update is called once per frame
    void Update()
    {
        
    }

    public void ActivateRandomChild()
    {
        TargetEnum[] enumValues = (TargetEnum[])System.Enum.GetValues(typeof(TargetEnum));
        int enumIndex = Random.Range(0, enumValues.Length);
        TargetEnum randomLetter = enumValues[enumIndex];

        string letterName = randomLetter.ToString();

        int randomNumber = Random.Range(1, 11);
        string numberName = randomNumber.ToString();

        Transform letterChild = transform.Find(letterName);

        if (letterChild != null)
        {
            Transform numberChild = letterChild.Find(numberName);

            if (numberChild != null)
            {
                numberChild.gameObject.SetActive(true);

                Debug.Log($"Ativado: {letterName}/{numberName}");
            }
        } else
        {

        }

        Debug.Log("Randomly selected letter: " + letterName);
    }
}
