using System.Text.RegularExpressions;
using TMPro;
using UnityEngine;
using UnityEngine.SceneManagement;
using UnityEngine.UI;
using System.Text.RegularExpressions;
public class GameOptions : MonoBehaviour
{
    public static GameOptions Instance { get; private set; }
    public string APIKey = string.Empty;
    public float mouseSensitivity = .1f;

    [SerializeField]
    private TMP_Text apiKeyInputField;
    [SerializeField]
    private TMP_Text fieldPlaceholder;
    [SerializeField]
    private GameObject mouseSensitivitySlider;
    // Start is called once before the first execution of Update after the MonoBehaviour is created
    void Start()
    {

    }

    // Update is called once per frame
    void Update()
    {

    }

    private void Awake()
    {
        if (Instance == null)
        {
            Instance = this;

            DontDestroyOnLoad(this.gameObject);

            this.mouseSensitivity = this.mouseSensitivitySlider.GetComponent<Slider>().value;
        }
        else if (Instance != this)
        {
            Destroy(gameObject);
        }
    }


    public void UpdateMouseSensitivity()
    {
        var sliderValue = mouseSensitivitySlider.GetComponent<Slider>().value;
        mouseSensitivity = sliderValue;
    }

    public void UpdatePlaceholderText(string placeholderText)
    {
        fieldPlaceholder.text = placeholderText;
    }
    public void UpdateApiKey()
    {
        string temp = apiKeyInputField.text;
        string invalidCharacters = @"[^a-zA-Z0-9_\.-]";
        string cleanedKey = Regex.Replace(temp, invalidCharacters, "");
        this.APIKey = cleanedKey;
        this.fieldPlaceholder.text = this.APIKey;
    }

    public void ClearPlaceholderText()
    {
        fieldPlaceholder.text = "";
    }
}
