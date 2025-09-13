import logging

logger = logging.getLogger(__name__)

class InstructionGenerator:
    def generate_instruction(self, angle_degrees, object_class, distance_meters):
        """Generate turn instruction based on angle and distance."""
        try:
            if abs(angle_degrees) < 10:
                instruction = f"Obstacle {object_class} detected {distance_meters} meters ahead. Move slightly to avoid."
            elif angle_degrees > 0:
                instruction = f"Obstacle {object_class} detected {distance_meters} meters away. Turn {abs(angle_degrees)} degrees left to avoid."
            else:
                instruction = f"Obstacle {object_class} detected {distance_meters} meters away. Turn {abs(angle_degrees)} degrees right to avoid."
            
            logger.info(f"Generated instruction: {instruction}")
            return instruction
        except Exception as e:
            logger.error(f"Error generating instruction: {str(e)}")
            return "Unable to generate navigation instruction."