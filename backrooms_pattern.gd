extends TextureRect

# Generate Backrooms-style wallpaper pattern
func _ready():
	create_backrooms_pattern()

func create_backrooms_pattern():
	# Create a simple repeating pattern that mimics Backrooms wallpaper
	var pattern_texture = ImageTexture.new()
	var image = Image.create(64, 64, false, Image.FORMAT_RGB8)
	
	# Base yellow/beige color
	var base_color = Color(0.71, 0.69, 0.47)
	var pattern_color = Color(0.65, 0.63, 0.42)
	var accent_color = Color(0.75, 0.73, 0.51)
	
	# Fill with base color
	image.fill(base_color)
	
	# Create vertical stripes pattern
	for x in range(64):
		for y in range(64):
			# Vertical stripes every 8 pixels
			if x % 16 < 2:
				image.set_pixel(x, y, pattern_color)
			elif x % 16 < 4:
				image.set_pixel(x, y, accent_color)
			
			# Add some horizontal elements
			if y % 32 < 2 and x % 8 < 6:
				image.set_pixel(x, y, pattern_color)
	
	# Create texture and apply
	pattern_texture.set_image(image)
	texture = pattern_texture
	stretch_mode = TextureRect.STRETCH_TILE