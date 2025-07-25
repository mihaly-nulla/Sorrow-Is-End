using UnityEngine;
using UnityEngine.InputSystem;
// Não precisamos de System.Collections, System.Collections.Generic, NUnit.Framework, System.Linq para esta versão simplificada de Ship

[RequireComponent(typeof(Rigidbody))]
public class Ship : MonoBehaviour //
{
    private PlayerControls shipInput;

    [Header("Handling")]
    public float mouseSensitivity = 0.1f; // Sensibilidade do mouse para controle de rotação

    [Header("Handling")]
    public float thrustStrength = 20; //
    public float rotSpeed = 5; //
    public float rollSpeed = 30; //
    public float rotSmoothSpeed = 10; //

    // Variáveis internas
    private Rigidbody rb; //
    private Quaternion targetRot; //
    private Quaternion smoothedRot; //
    private Vector3 thrusterInput; //
    private int numCollisionTouches; // (Mantido para suavidade de rotação ao "tocar" algo)

    void Awake()
    {
        InitRigidbody(); //
        targetRot = transform.rotation; //
        smoothedRot = transform.rotation; //
        shipInput = new PlayerControls();
    }

    void OnEnable()
    {
        shipInput?.Ship.Enable();
    }

    void OnDisable()
    {
        // Desabilita o Action Map para parar de receber inputs
        shipInput?.Ship.Disable();
    }

    void Update()
    {
        // A lógica de movimento agora é chamada incondicionalmente para controle direto
        HandleMovement(); //

        // Removida animação da escotilha
        // Removida lógica de HandleCheats
    }

    void HandleMovement()
    {

        float thrustInputX = shipInput.Ship.ThrustX.ReadValue<float>();
        float thrustInputY = shipInput.Ship.ThrustY.ReadValue<float>();
        float thrustInputZ = shipInput.Ship.ThrustZ.ReadValue<float>();

        thrusterInput = new Vector3(thrustInputX, thrustInputY, thrustInputZ);

        // Rotation input (Mouse X para yaw, Mouse Y para pitch, Q/E para roll)
        float yawInput = shipInput.Ship.Yaw.ReadValue<float>() * rotSpeed * mouseSensitivity / 100f;
        float pitchInput = shipInput.Ship.Pitch.ReadValue<float>() * rotSpeed * mouseSensitivity / 100f;
        float rollInput = shipInput.Ship.Roll.ReadValue<float>() * rollSpeed * Time.deltaTime;

        // Calculate rotation
        // A rotação é travada se a nave estiver em contato com algo
        if (numCollisionTouches == 0) //
        {
            var yaw = Quaternion.AngleAxis(yawInput, transform.up); //
            var pitch = Quaternion.AngleAxis(-pitchInput, transform.right); //
            var roll = Quaternion.AngleAxis(-rollInput, transform.forward); //

            targetRot = yaw * pitch * roll * targetRot; //

            smoothedRot = Quaternion.Slerp(transform.rotation, targetRot, Time.deltaTime * rotSmoothSpeed); //
        }
        else
        {
            // Se estiver em contato, a rotação é travada para a rotação atual da nave
            targetRot = transform.rotation; //
            smoothedRot = transform.rotation; //
        }
    }

    void FixedUpdate()
    {
        // Gravidade
        //
        Vector3 gravity = NBodySimulation.CalculateAcceleration(rb.position); //
        rb.AddForce(gravity, ForceMode.Acceleration); //

        // Propulsores
        //
        Vector3 thrustDir = transform.TransformVector(thrusterInput);
        rb.AddForce(thrustDir * thrustStrength, ForceMode.Acceleration);

        // Rotação
        if (numCollisionTouches == 0) //
        {
            rb.MoveRotation(smoothedRot); //
        }
    }

    // Método auxiliar para obter input de eixo (usado para thrusters e roll)
    int GetInputAxis(KeyCode negativeAxis, KeyCode positiveAxis) //
    {
        int axis = 0;
        if (Input.GetKey(positiveAxis))
        {
            axis++;
        }
        if (Input.GetKey(negativeAxis))
        {
            axis--;
        }
        return axis;
    }

    void InitRigidbody() //
    {
        rb = GetComponent<Rigidbody>(); //
        rb.interpolation = RigidbodyInterpolation.Interpolate; //
        rb.useGravity = false; // Desativa a gravidade padrão da Unity, a NBodySimulation lida com isso.
        rb.isKinematic = false; //
        rb.centerOfMass = Vector3.zero; //
        rb.collisionDetectionMode = CollisionDetectionMode.ContinuousSpeculative; //
    }

    // Métodos de colisão para controlar o 'numCollisionTouches'
    void OnCollisionEnter(Collision other) //
    {
        // Se a camada do objeto colidido estiver na groundedMask, incrementa
        // Removido 'groundedMask' específico, se quiser reintroduza um 'collisionMask' público.
        // Por enquanto, apenas detecta qualquer colisão para travar rotação.
        numCollisionTouches++;
    }

    void OnCollisionExit(Collision other) //
    {
        // Decrementa ao sair da colisão
        numCollisionTouches--;
    }

    // Método público para definir a velocidade do Rigidbody diretamente
    public void SetVelocity(Vector3 velocity) //
    {
        rb.linearVelocity = velocity;
    }

    // Propriedade para acesso ao Rigidbody, mantida para consistência e segurança
    public Rigidbody Rigidbody //
    {
        get
        {
            // Opcional: Adicionar lazy initialization aqui se 'rb' puder ser nulo depois de Awake.
            // No entanto, como InitRigidbody é chamado em Awake, geralmente já está inicializado.
            return rb;
        }
    }
}