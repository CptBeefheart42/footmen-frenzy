# Footmen Frenzy Specifications & Requirements

Executable gameplay requirements and specifications for **Footmen Frenzy** (9v3 and Solo),
traceable directly to automated unit tests, Lua simulation scenarios, and real Warcraft III 3.0
end-to-end (E2E) runs.

- Validate requirement syntax and test links: `./ff docs check` (also runs in `./ff check`)
- Build HTML documentation: `./ff docs build` (writes `build/docs/html/index.html`)

```{toctree}
:maxdepth: 2
:caption: Gameplay Requirements

requirements/shops
requirements/blink-zones
requirements/items-recipes
requirements/koth-colossals
requirements/bases-tech
requirements/hero-lifecycle
requirements/modes-economy
requirements/matrix
```

```{toctree}
:maxdepth: 1
:caption: Existing Design & Contracts

hero-picking
skins
veils
end-screen
result-contract
settings-format
```
