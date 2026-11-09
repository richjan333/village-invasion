extends Node
# Dev: `godot --path . -- --skipintro --cardtest`: the hand-over of the title cards (end of part 2 -> "3. část") must not flicker:
# the old card is still up when begin() fades it out and the new card comes in at once; the card must stay solid and carry the new text.
func run(main: Node) -> void:
	await get_tree().create_timer(2.0).timeout
	var hud = main.hud
	hud.card_in("2. část – KONEC", "t", "Krávy nalezeny.", 0.3, 0.6)
	await get_tree().create_timer(1.6).timeout
	var first = hud._card
	hud.card_out(0.6)                                  # Part3Story.begin() ...
	hud.card_in("3. část – Čmelák", "Ráno", "Tři krávy jsou doma.", 0.6, 1.0)      # ... and _talk_bozenka() straight after
	var min_a := 1.0
	var vanished := 0
	var t := 0.0
	while t < 2.2:
		await get_tree().process_frame
		t += get_process_delta_time()
		if not is_instance_valid(hud._card):
			vanished += 1
		else:
			min_a = minf(min_a, hud._card.color.a)
	var ok: bool = vanished == 0 and min_a > 0.97 and is_instance_valid(hud._card) and hud._card_label.text.begins_with("3. ČÁST")
	print("CARDTEST ", "PASS" if ok else "FAIL", " min alpha=%.2f frames without card=%d text='%s' same card=%s" % [min_a, vanished, hud._card_label.text.replace("\n", "|") if is_instance_valid(hud._card) else "-", str(hud._card == first)])
	await hud.card_out(0.3)
	print("CARDTEST after card_out: card gone=", hud._card == null)
	get_tree().quit()
