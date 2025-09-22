# Simple gun sprite data in a format we can use
# This creates a basic gun shape using simple rectangles

gun_data = """
Frame 1 (Idle): 64x64 pixels
- Dark rectangle at (20,35) size 15x25 for grip
- Medium rectangle at (35,30) size 25x15 for body  
- Light rectangle at (55,32) size 8x11 for barrel

Frame 2 (Flash 1): 64x64 pixels
- Same gun + small yellow circle at (65,37) radius 5

Frame 3 (Flash 2): 64x64 pixels  
- Same gun + large yellow circle at (68,37) radius 8
"""

print(gun_data)