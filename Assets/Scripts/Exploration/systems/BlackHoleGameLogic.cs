using Unity.VisualScripting;
using UnityEngine;

public class BlackHoleGameLogic : MonoBehaviour
{
    private PostProcessingController ControllerInstance;
    private bool shouldObserve = true;
    public GameObject BlackHole;
    public GameObject Star;
    // Start is called once before the first execution of Update after the MonoBehaviour is created
    void Start()
    {
        this.ControllerInstance = PostProcessingController.Instance;
    }



    // Update is called once per frame
    void Update()
    {
        if (this.shouldObserve)
        {
            //Debug.Log("Observing PostProcessingController state...");
            if (this.ControllerInstance != null)
            {
                if (ControllerInstance.GetState())
                {
                    //Debug.Log("State changed to BlackHole mode. Activating BlackHole and deactivating Star.");
                    Star.SetActive(false);
                    BlackHole.SetActive(true);

                    shouldObserve = false;
                }
            }
        }
        
    }
}
