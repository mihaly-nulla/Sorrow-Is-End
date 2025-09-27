using System.Threading.Tasks;
using UnityEngine;

public class TextInputGrabber : MonoBehaviour
{
    [Header("Retrieved value from the input field")]
    [SerializeField] private string InputText = string.Empty;
    private TaskCompletionSource<string> tcs;

    public void GrabInputField(string input)
    {
        this.InputText = input;

        if (tcs != null && !tcs.Task.IsCompleted)
        {
            tcs.SetResult(this.InputText);
            tcs = null;
        }
    }

    public Task<string> WaitUntilInputReceivedAsync()
    {
        tcs = new TaskCompletionSource<string>();

        return tcs.Task;
    }

    // Start is called once before the first execution of Update after the MonoBehaviour is created
    void Start()
    {
        
    }

    // Update is called once per frame
    void Update()
    {
        
    }
}
