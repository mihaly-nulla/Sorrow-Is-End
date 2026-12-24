using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using UnityEngine;

public class LocationTrigger : MonoBehaviour
{
    private LocationData LocationIntel;

    private void Awake()
    {
        this.LocationIntel = GetComponent<LocationData>();
    }

    private void OnTriggerEnter(Collider other)
    {
        if (other.CompareTag("Player"))
        {
            if (LocationIntel.LocationName == "??")
            {
                Debug.Log("Área de interesse desconhecida. Possibilidade de aquisição de dados!");
            }
            else
            {
                Debug.Log($"Adentrando em {LocationIntel.LocationName}");
            }
        }
    }

}
