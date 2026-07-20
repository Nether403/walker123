extends GutTest
## Procedural SFX tone synthesis.

func test_make_tone_produces_valid_wav():
	var sfx = load("res://scripts/ui/sfx.gd").new()
	var w: AudioStreamWAV = sfx.make_tone(440.0, 0.1, 22050)
	assert_eq(w.format, AudioStreamWAV.FORMAT_16_BITS)
	assert_eq(w.mix_rate, 22050)
	# 0.1s at 22050 Hz mono 16-bit -> ~2205 samples * 2 bytes
	assert_almost_eq(w.data.size(), 2205 * 2, 20)
	sfx.free()


func test_make_tone_handles_tiny_duration():
	var sfx = load("res://scripts/ui/sfx.gd").new()
	var w: AudioStreamWAV = sfx.make_tone(440.0, 0.0, 22050)
	assert_gt(w.data.size(), 0, "should still yield at least one sample")
	sfx.free()
