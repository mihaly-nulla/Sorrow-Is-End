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

    private CompanionCreator GAICompanionCreator;

    [Header("Input System Reference")]
    [SerializeField] private SpaceShip spaceShip;
    private InputAction leftClickAction;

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

    private async void HandleFirstTimeEntry()
    {
        this.PlayerSpaceNavigator.SetActive(false);

        spaceShip.GetInputSystem.UI.Enable();

        leftClickAction = spaceShip.GetInputSystem.UI.LeftClick;
        leftClickAction.Enable();

        FirstTime = false;

        if (shouldCountToGameState)
        {
            PostProcessingController.Instance.IncrementGameStateValue();
            PostProcessingController.Instance.AugmentSaturationIntensity();
            PostProcessingController.Instance.ReduceVignetteIntensity();
        }
        OrbitEvents.OnPlayerEnteredOrbitFirstTime?.Invoke(celestialBody);

        this.OutputScreen.SetActive(false);
        this.InputScreen.SetActive(false);

        string firstResponse = await DialogueBuilder.BuildNPCResponse(EnvironmentIntel.EnvironmentID, "test", this.GAICompanionCreator, "", "");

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

            string userInputText = await textGrabber.WaitUntilInputReceivedAsync();

            string secondResponse = await DialogueBuilder.BuildNPCResponse(EnvironmentIntel.EnvironmentID, "test", this.GAICompanionCreator, userInputText, "");

            this.InputScreen.SetActive(false);
            if (this.SimpleMeshReferenceHolder != null)
            {
                SimpleMeshReferenceHolder.SetActive(false);
                // Sua lógica de spawner precisa de um ID de emoção (ex: "F" para Felicidade)
                Spawner.LoadCelestialVariant(secondResponse);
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

