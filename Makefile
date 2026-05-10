# Name of the executable
NAME = cub3D
.DEFAULT_GOAL := all

# Compiler and flags
CC = cc
BREW_DEPS = cmake glfw cjson curl
BREW_PREFIX = $(shell if command -v brew >/dev/null 2>&1; then brew --prefix; fi)
CFLAGS = -Wall -Wextra -g -O2 \
	-I$(BREW_PREFIX)/include \
	-I$(BREW_PREFIX)/opt/curl/include \
	-I./includes \
	-I./MLX42/include

# Linker flags
LDFLAGS = \
	-L$(BREW_PREFIX)/lib \
	-L$(BREW_PREFIX)/opt/curl/lib \
	-lglfw -pthread -lm -lcurl -lcjson \
	-framework Cocoa -framework OpenGL -framework IOKit

# Libraries
LIBMLX = ./MLX42
MLX_42 = $(LIBMLX)/build/libmlx42.a

# Include paths
INCLUDES = -Iincludes -I$(LIBMLX)/include
HEADERS = includes/cub3D.h includes/libft.h includes/gc_alloc.h includes/vec.h

# Source files
SRC = \
	src/parsing.c \
	src/color_utils.c \
	src/main.c \
	src/shading.c \
	src/texture.c \
	src/ray.c \
	src/rays.c \
	src/utils.c \
	src/minimap.c \
	src/movement.c \
	src/sprites.c \
	src/hands.c \
	src/free.c \
	src/api.c

OBJ = $(SRC:.c=.o)

# --- STB Image headers download ---
STB_DIR := includes
STB_HEADERS := \
	$(STB_DIR)/stb_image.h \
	$(STB_DIR)/stb_image_write.h

$(STB_HEADERS): | deps
	@mkdir -p $(STB_DIR)
	@if [ ! -f $(STB_DIR)/stb_image.h ]; then \
		curl -L https://raw.githubusercontent.com/nothings/stb/master/stb_image.h \
		-o $(STB_DIR)/stb_image.h; \
	fi
	@if [ ! -f $(STB_DIR)/stb_image_write.h ]; then \
		curl -L https://raw.githubusercontent.com/nothings/stb/master/stb_image_write.h \
		-o $(STB_DIR)/stb_image_write.h; \
	fi

# Ensure movement.o waits on STB headers
src/movement.o: $(STB_HEADERS)

# Rule for building the final executable
all: $(NAME)

check_brew:
	@command -v brew >/dev/null 2>&1 || { echo "brew is needed for this project. please install it"; exit 1; }

deps: check_brew
	@missing=""; \
	for dep in $(BREW_DEPS); do \
		if ! brew list --versions $$dep >/dev/null 2>&1; then \
			missing="$$missing $$dep"; \
		fi; \
	done; \
	if [ -n "$$missing" ]; then \
		echo "Installing dependencies:$$missing"; \
		brew install $$missing; \
	fi

# Compile libft library
libft/libft.a: FORCE | deps
	$(MAKE) -C ./libft
	$(MAKE) bonus -C ./libft

# Clone MLX42 if missing
mlx_clone: | deps
	@if [ ! -d "$(LIBMLX)" ]; then \
		echo "Cloning MLX42..."; \
		git clone https://github.com/codam-coding-college/MLX42.git $(LIBMLX); \
	fi

# Build MLX42 library
$(MLX_42): mlx_clone
	@if [ ! -f "$(MLX_42)" ]; then \
		echo "Building MLX42..."; \
		cmake $(LIBMLX) -B $(LIBMLX)/build -DCMAKE_PREFIX_PATH="$(BREW_PREFIX)" && $(MAKE) -C $(LIBMLX)/build -j4; \
	fi

# Compile object files
%.o: %.c $(HEADERS) | mlx_clone
	$(CC) $(CFLAGS) $(INCLUDES) -o $@ -c $<

# Link executable
$(NAME): $(OBJ) libft/libft.a $(MLX_42)
	$(CC) $(CFLAGS) $(OBJ) libft/libft.a $(MLX_42) -o $(NAME) $(LDFLAGS)

# Clean object files
clean:
	rm -rf $(OBJ)
	rm -rf $(LIBMLX)/build
	make -C libft clean

# Full clean
fclean: clean
	rm -f $(NAME)
	make fclean -C libft

# Rebuild
re: fclean all

# Bonus
bonus: $(NAME)

FORCE:

.PHONY: all clean fclean re bonus mlx_clone check_brew deps FORCE
