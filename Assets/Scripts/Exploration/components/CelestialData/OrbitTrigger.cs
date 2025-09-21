using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using UnityEngine;

public class OrbitTrigger : MonoBehaviour
{ 
    private CelestialData EnvironmentIntel;
    private bool FirstTime = true;
    private CelestialBody celestialBody;
    public bool shouldCountToGameState = true;
    public GameObject SimpleMeshReferenceHolder;
    public CelestialSpawner Spawner;

    private void Awake()
    {
        celestialBody = GetComponentInParent<CelestialBody>();
        if (celestialBody == null)
        {
            Debug.LogError("OrbitTrigger não encontrou um CelestialBody no GameObject pai.", this);
            enabled = false;
        }

        this.EnvironmentIntel = GetComponent<CelestialData>();
    }

    private void OnTriggerEnter(Collider other)
    {
        if (other.CompareTag("Player"))
        {
            
            if(FirstTime)
            {

                FirstTime = false;
                if (shouldCountToGameState)
                {
                    PostProcessingController.Instance.IncrementGameStateValue();
                    PostProcessingController.Instance.AugmentSaturationIntensity();
                    PostProcessingController.Instance.ReduceVignetteIntensity();
                }
                OrbitEvents.OnPlayerEnteredOrbitFirstTime?.Invoke(celestialBody);
                DialogueBuilder.BuildNPCResponse(EnvironmentIntel.EnvironmentID, "test", "Olá, viajante! Vejo que você está explorando o sistema solar. Se precisar de alguma informação sobre este ambiente ou quiser conversar, estou aqui para ajudar!").ConfigureAwait(false);

                if (this.SimpleMeshReferenceHolder != null)
                {
                    SimpleMeshReferenceHolder.SetActive(false);
                    Spawner.LoadCelestialVariant("F");

                }


                //if (this.SimpleMeshReferenceHolder != null)
                //{
                //    SimpleMeshReferenceHolder.SetActive(false);

                //    PlanetSpawner.LoadRandomPlanetVariant(CelestialResourceID, "A", SimpleMeshReferenceHolder.transform);
                    
                //}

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

