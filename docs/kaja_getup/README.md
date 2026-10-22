# Kája: vstávání v úvodním filmu

Tripo nemá preset vstávání ze spaní (katalog: `tripo docs --topic commands/process`). Vyzkoušeno na Kájově modelu (rig v1, task `02ff9dad-68a4-4d69-bc12-cd28baff8df3`, animace task `fddb84ad-6ae4-441a-8c15-2fa825d76a87`): `sit` je dřep, `scratch` předklon s rukama, `make_a_call_01` sezení s rukou u ucha. Utraceno 55 kreditů.
Hra používá rig v2 (`assets/tripo/kaja_rig.glb`), proto se vstávání dělá ručně na jeho kostře: `Story._sit_mech` (předklon páteře, přitažená kolena, ruce se opřou o matraci) a `Story._stand_mech` (předklon nad kolena, ruce na kolena, rozvinutí).
Snímky: `getup_frames.png`. Test: `godot --headless --path . -- --introtest --nohighlight`.
