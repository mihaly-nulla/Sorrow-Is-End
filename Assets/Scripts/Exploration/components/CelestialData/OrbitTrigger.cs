using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using UnityEngine;

public class OrbitTrigger : MonoBehaviour
{ 
    private CelestialData EnvironmentIntel;

    private void Awake()
    {
        this.EnvironmentIntel = GetComponent<CelestialData>();
    }

    private void OnTriggerEnter(Collider other)
    {
        if (other.CompareTag("Player"))
        {
            if(EnvironmentIntel.EnvironmentName == "?")
            {
                Debug.Log("Influência gravitacional de objeto desconhecido detectada.");
            } else
            {
                Debug.Log($"Influência gravitacional de {EnvironmentIntel.EnvironmentName} detectada!");
            }
        }
    }

}

