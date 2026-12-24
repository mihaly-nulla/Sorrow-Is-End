---
trigger: always_on
---

# Sorrow-Is-End — Unity 6 + A.T.L.A.S Engineering Rules

## 1. Engine & Compatibility (Unity 6 LTS Agnostic)
- Target **Unity 6 (6000.x / LTS)** with **Universal Render Pipeline (URP)** and the **New Input System** (`UnityEngine.InputSystem`).
- **Do not** rely on patch-specific preview APIs or hardcode a specific minor/patch version (e.g., `6000.4.x`) in code or tooling; prefer stable Unity 6 LTS APIs.
- Preserve existing scene, prefab, and `ScriptableObject` serialization contracts (`[SerializeField]`, GUIDs, `.meta` files). Never create or delete `.cs` files without considering Unity `.meta` consistency.

## 2. Project Architecture Boundaries
- `Assets/Scripts/PhysicsSimulation/`: N-body gravity (`NBodySimulation`), `SpaceShip` 6-DOF controls, `FloatingPointManager`.
- `Assets/Scripts/Exploration/`: Orbit triggers (`OrbitTrigger`), procedural celestial spawning (`CelestialSpawner`), AI dialogue orchestration (`DialogueBuilder`), and database builders (`CompanionCreator`, `SolarSystemDatabaseBuilder`).
- `Assets/Scripts/UI/`: Menus (`MainMenuSystem`, `GameOptions`), HUD (`ShipHud`, `SpaceNavigator`), dialogue input (`TextInputGrabber`), and URP `UiRenderFeature` / `UIRenderPass`.
- `Assets/Scripts/DLLs/ATLAS/`: Integration layer with `Genesis.dll` (`A.T.L.A.S` framework, located at `T:\Dev\AI\A.T.L.A.S`), Newtonsoft serialization/storage adapters, and DTO mappers.

## 3. Unity Performance & Threading Invariants
- **Zero Per-Frame Allocations**: Avoid LINQ, closures, string concatenation, or `new` heap allocations inside `Update()`, `FixedUpdate()`, and URP render passes.
- **Main Thread Marshalling**: Any async LLM, HTTP, SSE, or `Channel<T>` callback from `A.T.L.A.S` / `Genesis.dll` must be marshalled back to the Unity Main Thread before touching `GameObject`, `Transform`, UI, or UnityEngine APIs.
- **IL2CPP & Stripping**: When updating `Genesis.dll` or adding reflection/JSON-serialized types, ensure `link.xml` preserves required assemblies and types.

## 4. A.T.L.A.S Integration Context
- `Genesis.dll` targets `netstandard2.1`.
- Be aware of the API evolution in `T:\Dev\AI\A.T.L.A.S`: `Sorrow-Is-End` currently uses the legacy `Genesis.Atlas.Instance` API, while `T:\Dev\AI\A.T.L.A.S` now provides `AtlasFacade`, `SpatialPresenceManager`, MCP tool calling (`Genesis.Tools.Mcp`), and `AtlasUnityBridge`. Verify which API surface is active in `Assets/Scripts/DLLs/ATLAS/Genesis.dll` before writing integration code.
