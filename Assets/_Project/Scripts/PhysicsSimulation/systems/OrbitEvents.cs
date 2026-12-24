using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

public static class OrbitEvents
{
    public static Action<CelestialBody> OnPlayerEnteredOrbitFirstTime;
    public static Action<CelestialBody> OnPlayerExitOrbit;
}
