# Sorrow Is End

Space exploration and AI-companion narrative game built with **Unity 6 (LTS-compatible)**, **Universal Render Pipeline (URP)**, the **New Input System**, and the **A.T.L.A.S** character/narrative framework (`Genesis.dll`).

---

## Project Structure

```text
Assets/
├── _Project/                 # First-party game assets and code
│   ├── Graphics/             # Custom sprites and UI textures
│   ├── InputSystem/          # PlayerControls.inputactions & SorrowIsEnd.Input.asmdef
│   ├── Materials/            # Custom materials and shaders
│   ├── Models/               # First-party 3D models
│   ├── Scenes/               # MainMenu, SolarSystem0, and test/creation scenes
│   ├── Scripts/              # Modular C# assemblies (.asmdef)
│   │   ├── Core/             # Shared config & abstractions (GameOptions, IDialogueInput)
│   │   ├── DLLs/ATLAS/       # Genesis.dll, Newtonsoft adapters & DTO mappers
│   │   ├── Exploration/      # OrbitTrigger, CelestialSpawner, DialogueBuilder, PostProcessing
│   │   ├── PhysicsSimulation/# NBodySimulation, SpaceShip, FloatingPointManager, OrbitEvents
│   │   └── UI/               # Menus, HUD, SpaceNavigator, TextInputGrabber, URP UI pass
│   ├── Settings/             # URP & post-processing profiles
│   ├── SFX/                  # Custom audio
│   └── Tests/EditMode/       # Unity Test Framework EditMode unit tests
├── ThirdParty/               # Store & package assets (HiRezSpaceshipsCreatorFree, SlimUI, TextMesh Pro, SceneTemplateAssets)
├── Plugins/                  # CW (SpaceGraphicsToolkit, Planet Forge, Gas Giant Forge), OriginShift
└── Resources/                # Runtime Resources.Load assets (e.g., Celestials/)
```

> [!WARNING]
> **TextMesh Pro**: `TextMesh Pro` lives in `Assets/ThirdParty/TextMesh Pro/`. Do **not** run *Window > TextMeshPro > Import TMP Essential Resources*, as it would recreate a duplicate `Assets/TextMesh Pro/Resources/TMP Settings.asset` at the root.

---

## Local Verification Commands (Unity CLI)

```powershell
# Check Git/LFS & ignore hygiene
unity vcs doctor --project-path "."

# Recompile and check console errors
unity command script recompile --project-path "."
unity command console status --project-path "."

# Run EditMode tests
unity command test run --mode editor --project-path "."
```

---

## CI/CD (GitHub Actions)

`.github/workflows/unity-check.yml` runs compilation checks and EditMode tests on pushes and pull requests to `develop` and `main` using `game-ci/unity-test-runner@v4` (`unityVersion: auto` from `ProjectSettings/ProjectVersion.txt`).

### Required Repository Secrets
- **Unity Personal**: `UNITY_LICENSE` (contents of your `.ulf` license file)
- **Unity Pro / Enterprise**: `UNITY_EMAIL`, `UNITY_PASSWORD`, and `UNITY_SERIAL`

> [!NOTE]
> When migrating `ProjectSettings/ProjectVersion.txt` to a new Unity 6 LTS patch, verify that the corresponding `unityci/editor` Docker image tag exists on Docker Hub.
