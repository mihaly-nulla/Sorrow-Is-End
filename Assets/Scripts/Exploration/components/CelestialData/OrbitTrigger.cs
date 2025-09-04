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
                Debug.Log("DEVE TER O CODIGO DE FLUXO DE DIALOGO");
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

