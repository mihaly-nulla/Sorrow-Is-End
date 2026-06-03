using Genesis;
using Genesis.Factory.Universe.CreationModule.entities.region;
using PlayerTools;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using TMPro;
using UnityEngine;
using UnityEngine.InputSystem;

public class OrbitTrigger : MonoBehaviour
{ 
    private CelestialData EnvironmentIntel;
    private bool FirstTime = true;
    private CelestialBody celestialBody;
    public bool shouldCountToGameState = true;
    public GameObject SimpleMeshReferenceHolder;
    public CelestialSpawner Spawner;

    [Header("SpaceNavigator References")]
    public GameObject PlayerSpaceNavigator;

    [Header("References to Input/Output Screens")]
    public GameObject InputScreen;

    public GameObject OutputScreen;
    public TMP_Text OutputTextField;
    public TMP_Text InputTextField;

    private CompanionCreator GAICompanionCreator;

    [Header("Input System Reference")]
    [SerializeField] private SpaceShip spaceShip;
    private InputAction leftClickAction;

    public List<CelestialBody> CelestialSatelites = new List<CelestialBody>();
    private SolarSystemDatabaseBuilder databaseBuilder;
    private void Awake()
    {
        celestialBody = GetComponentInParent<CelestialBody>();
        if (celestialBody == null)
        {
            Debug.LogError("OrbitTrigger não encontrou um CelestialBody no GameObject pai.", this);
            enabled = false;
        }

        this.GAICompanionCreator= FindAnyObjectByType<CompanionCreator>();


        this.EnvironmentIntel = GetComponent<CelestialData>();

        this.databaseBuilder = FindAnyObjectByType<SolarSystemDatabaseBuilder>();
    }

    private Task WaitForClick(InputAction action)
    {
        var tcs = new TaskCompletionSource<bool>();

        void OnClick(InputAction.CallbackContext context)
        {
            if (context.performed)
            {
                action.performed -= OnClick;

                tcs.SetResult(true);
            }
        }

        action.performed += OnClick;
        return tcs.Task;
    }

    private void CopyEnvironmentContents(CelestialData source)
    {
        this.EnvironmentIntel.EnvironmentID = source.EnvironmentID;
        this.EnvironmentIntel.EnvironmentName = source.EnvironmentName;
        this.EnvironmentIntel.EnvironmentType = source.EnvironmentType;
        this.EnvironmentIntel.EnvironmentDescription = source.EnvironmentDescription;
        this.EnvironmentIntel.EnvironmentHistoryTheory = source.EnvironmentHistoryTheory;
        this.EnvironmentIntel.EnvironmentCharacteristics = new List<string>(source.EnvironmentCharacteristics);
        this.EnvironmentIntel.Temperature = source.Temperature;
        this.EnvironmentIntel.PredominantElements = new List<string>(source.PredominantElements);
        this.EnvironmentIntel.Locations = new List<LocationData>(source.Locations);
    }

    private async void HandleFirstTimeEntry()
    {
        Debug.Log("This is First Time Entry");
        this.PlayerSpaceNavigator.SetActive(false);

        spaceShip.GetInputSystem.UI.Enable();

        leftClickAction = spaceShip.GetInputSystem.UI.LeftClick;
        leftClickAction.Enable();

        FirstTime = false;

        OrbitEvents.OnPlayerEnteredOrbitFirstTime?.Invoke(celestialBody);

        this.OutputScreen.SetActive(false);
        this.InputScreen.SetActive(false);

        string firstResponse = await DialogueBuilder.BuildNPCResponse(EnvironmentIntel.EnvironmentID, "chica", this.GAICompanionCreator, "", "");

        Debug.Log($"Resposta da IA: {firstResponse}");

        this.OutputTextField.text = firstResponse;

        this.OutputScreen.SetActive(true);

        await WaitForClick(leftClickAction);

        this.OutputTextField.text = string.Empty;
        this.OutputScreen.SetActive(false);

        this.InputScreen.SetActive(true);

        var textGrabber = this.InputScreen.GetComponent<TextInputGrabber>();

        if (textGrabber != null)
        {
            this.InputTextField.text = string.Empty;
            string userInputText = await textGrabber.WaitUntilInputReceivedAsync();
            string originalPrompt = userInputText;
            var validResponses = new HashSet<string> { "A", "C", "E", "F", "T" };
            bool isValidResponse = false;
            string secondResponse = null;
            int attempts = 0;
            while (!isValidResponse && attempts < 3)
            {
                attempts++;
                secondResponse = await DialogueBuilder.BuildNPCResponse(EnvironmentIntel.EnvironmentID, "chica", this.GAICompanionCreator, userInputText, "");

                string cleanedResponse = secondResponse?.Trim();

                if (validResponses.Contains(cleanedResponse))
                {
                    isValidResponse = true;
                    secondResponse = cleanedResponse;
                    Debug.Log($"Resposta válida recebida: {secondResponse}");
                } else
                {
                    userInputText = $"[Instrução do Sistema: Sua resposta anterior '{secondResponse}' foi inválida. Sua resposta DEVE ser um único caractere: A, C, E, F, ou T.]\n\n{originalPrompt}";
                }
            }

            this.InputScreen.SetActive(false);

            if (this.SimpleMeshReferenceHolder != null)
            {
                SimpleMeshReferenceHolder.SetActive(false);
                // Sua lógica de spawner precisa de um ID de emoção (ex: "F" para Felicidade)
                if(this.CelestialSatelites.Count > 0)
                {
                    foreach(var satelite in this.CelestialSatelites)
                    {
                        var spawner = satelite.GetComponentInChildren<CelestialSpawner>();
                        var simpleMeshRef = satelite.GetComponentInChildren<SimpleMeshReference>();
                        simpleMeshRef.gameObject.SetActive(false);

                        spawner.LoadCelestialVariant("A");
                    }
                    
                }

                CelestialData celestialData = Spawner.LoadCelestialVariant(secondResponse);

                Debug.Log($"CelestialData carregado: {celestialData.EnvironmentName}, ID: {celestialData.EnvironmentID}");

                if(celestialData != null)
                {
                    CopyEnvironmentContents(celestialData);

                    if(this.databaseBuilder != null)
                    {
                       this.databaseBuilder.BuildSolarSystem();
                    }
                    else
                    {
                        Debug.LogError("SolarSystemDatabaseBuilder não encontrado na cena.");
                    }
                }

                string thirdResponse = await DialogueBuilder.BuildNPCResponse(EnvironmentIntel.EnvironmentID, "chica", this.GAICompanionCreator, userInputText, secondResponse);

                Debug.Log($"Resposta final da IA: {thirdResponse}");

                this.OutputTextField.text = thirdResponse;

                this.OutputScreen.SetActive(true);

                await WaitForClick(leftClickAction);

                this.OutputTextField.text = string.Empty;
                this.OutputScreen.SetActive(false);

                spaceShip.GetInputSystem.UI.Disable();
                leftClickAction.Disable();

                if (shouldCountToGameState)
                {
                    PostProcessingController.Instance.IncrementGameStateValue();
                    PostProcessingController.Instance.AugmentSaturationIntensity();
                    PostProcessingController.Instance.ReduceVignetteIntensity();
                }

                this.PlayerSpaceNavigator.SetActive(true);

                this.spaceShip.OrbitControlFlag = true;
            }

        }
    }

    private void OnTriggerEnter(Collider other)
    {
        if (other.CompareTag("Player"))
        {
            
            if(FirstTime)
            {

                HandleFirstTimeEntry();

            }

            //PostProcessingController.Instance.DeactivateFeature();
        }
    }

    private void OnTriggerExit(Collider other)
    {
        if (other.CompareTag("Player"))
        {
            if (EnvironmentIntel.EnvironmentName == "?")
            {
                Debug.Log("Deixando influência gravitacional de objeto desconhecido detectada.");
            }
            else
            {
                Debug.Log($"Deixando influência gravitacional de {EnvironmentIntel.EnvironmentName} detectada!");
            }

            //PostProcessingController.Instance.ActivateFeature();
        }
    }
}

