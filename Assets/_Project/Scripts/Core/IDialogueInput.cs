using System.Threading.Tasks;

public interface IDialogueInput
{
    Task<string> WaitUntilInputReceivedAsync();
}
