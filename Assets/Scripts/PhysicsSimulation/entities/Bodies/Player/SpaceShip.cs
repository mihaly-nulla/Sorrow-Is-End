using Unity.VisualScripting;
using UnityEngine;
using UnityEngine.InputSystem;
// Não precisamos de System.Collections, System.Collections.Generic, NUnit.Framework, System.Linq para esta versão simplificada de Ship

[RequireComponent(typeof(Rigidbody))]
public class SpaceShip : MonoBehaviour //
{

    private PlayerControls shipInput;
    public LayerMask groundedMask;
    private bool shipIsPiloted = true;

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
    private bool lockRotation = false;

    private CelestialBody orbitingBody; //
    private bool isOrbitLocked = false;
    public CelestialBody ignoreBody;
    public float lockOrbitSmoothTime = 0.5f;

    public bool OrbitControlFlag = false;

    void Awake()
    {
        InitRigidbody(); //
        targetRot = transform.rotation; //
        smoothedRot = transform.rotation; //
        shipInput = new PlayerControls();
        try
        {
            mouseSensitivity = GameOptions.Instance.mouseSensitivity;
            if (mouseSensitivity <= 0)
            {
                mouseSensitivity = 0.1f;
            }
        }
        catch
        {
            mouseSensitivity = 0.1f;
        }
    }

    private void DisableShipInput()
    {
        shipInput?.Ship.Disable();
        OrbitEvents.OnPlayerEnteredOrbitFirstTime -= HandlePlayerEnterOrbit;
    }

    private void EnableShipInput()
    {
        shipInput?.Ship.Enable();
        OrbitEvents.OnPlayerEnteredOrbitFirstTime += HandlePlayerEnterOrbit;
    }

    void OnEnable()
    {
        EnableShipInput();
        shipInput.Debug.Enable();
    }

    void OnDisable()
    {
        DisableShipInput();
    }

    private void HandlePlayerEnterOrbit(CelestialBody body) //
    {
        Debug.Log("LIDANDO COM ORBITA");
        isOrbitLocked = true;
        orbitingBody = body;
        DisableShipInput();
    }

    void Update()
    {
        if (!isOrbitLocked)
        {
            HandleMovement();
        }

        else
        {
            if (this.OrbitControlFlag)
            {
                Debug.Log($"Tecla para destravar pressionada. Retomando o controle da nave.");
                isOrbitLocked = false;
                orbitingBody = null;
                EnableShipInput();
                this.OrbitControlFlag = false;
            }
        }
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
        /*if (numCollisionTouches == 0) //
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
        }*/

        if (!lockRotation)
        {
            var yaw = Quaternion.AngleAxis(yawInput, transform.up); //
            var pitch = Quaternion.AngleAxis(-pitchInput, transform.right); //
            var roll = Quaternion.AngleAxis(-rollInput, transform.forward); //

            targetRot = yaw * pitch * roll * targetRot; //

            smoothedRot = Quaternion.Slerp(transform.rotation, targetRot, Time.deltaTime * rotSmoothSpeed);
        } else
        {
            targetRot = transform.rotation;
            smoothedRot = transform.rotation;
        }
    }

    void FixedUpdate()
    {
        if (!isOrbitLocked) 
        {
            // Gravidade
            //
            Vector3 gravity = NBodySimulation.CalculateAcceleration(rb.position, ignoreBody); //
            rb.AddForce(gravity, ForceMode.Acceleration); //

            // Propulsores
            //
            Vector3 thrustDir = transform.TransformVector(thrusterInput);
            rb.AddForce(thrustDir * thrustStrength, ForceMode.Acceleration);

            /*if (rb.linearVelocity.magnitude > maxSpeed)
            {
                rb.linearVelocity = rb.linearVelocity.normalized * maxSpeed;
            }*/

            // Rotação
            if (!lockRotation) //
            {
                rb.MoveRotation(smoothedRot); //
            }
        } else
        {

            //rb.linearVelocity = Vector3.zero;
            rb.angularVelocity = Vector3.zero;

            if (orbitingBody != null)
            {
                //rb.linearVelocity = orbitingBody.CelestialVelocity;
                rb.linearVelocity = Vector3.Lerp(rb.linearVelocity, orbitingBody.CelestialVelocity, Time.fixedDeltaTime / lockOrbitSmoothTime);
            }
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
        rb.interpolation = RigidbodyInterpolation.Interpolate; 
        rb.useGravity = false; 
        rb.isKinematic = false; 
        rb.centerOfMass = Vector3.zero; 
        rb.collisionDetectionMode = CollisionDetectionMode.ContinuousSpeculative; 
    }

    // Métodos de colisão para controlar o 'numCollisionTouches'
    void OnCollisionEnter(Collision other) //
    {
        if (groundedMask == (groundedMask | 1 << other.gameObject.layer))
        {
            this.lockRotation = true;
        }
    }

    void OnCollisionExit(Collision other)
    {
        if (groundedMask == (groundedMask | (1 << other.gameObject.layer)))
        {
            this.lockRotation = false;
        }
    }

    // Método público para definir a velocidade do Rigidbody diretamente
    public void SetVelocity(Vector3 velocity) //
    {
        rb.linearVelocity = velocity;
    }

    // Propriedade para acesso ao Rigidbody, mantida para consistência e segurança
    public Rigidbody RigidbodyReference //
    {
        get
        {
            // Opcional: Adicionar lazy initialization aqui se 'rb' puder ser nulo depois de Awake.
            // No entanto, como InitRigidbody é chamado em Awake, geralmente já está inicializado.
            return rb;
        }
    }

    public bool ShowHUD
    {
        get
        {
            return shipIsPiloted;
        }
    }

    public PlayerControls GetInputSystem
    {
        get
        {
            return shipInput;
        }
    }
}