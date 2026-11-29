# Генерация города: что изменено (Этапы 3–6)

Запуск проверок:
- `godot --headless --path NeonCityGodot --script res://tools/city_verify.gd` — логика (граф, планировщик, 3×3, сверка с Python-эталоном), код выхода 1 при ошибке.
- Сцена `res://scenes/test_3x3.tscn` — 3×3 чанка, статистика (draw calls, FPS, треугольники), F1 = оверлей (контуры, стрелки фасадов, границы кварталов).
- `python3 tools/city_sim/check_3x3.py` — то же без Godot.

Новые файлы: `scripts/road_graph.gd`, `scripts/cell_rng.gd`, `scripts/lot_planner.gd`, `data/city_catalog.json`, `scripts/test_3x3.gd`, `scenes/test_3x3.tscn`, `tools/city_verify.gd`, `tools/city_sim/*`.
Изменён: `scripts/city_streamer.gd` (дороги, нарезка кварталов, размещение, индекс чанка). Остальное (загрузка GLB, очередь, MultiMesh, коллизии, районы, материалы) не тронуто. Ассеты не удалялись.

Фасады: по умолчанию «перед модели = −Z». Если у модели не так — `FACADE_QUARTERS` в `tools/city_sim/gen_catalog.py` и перегенерировать каталог.
Экспорт: добавьте `*.json` в фильтр ресурсов, иначе `data/city_catalog.json` не попадёт в сборку.
