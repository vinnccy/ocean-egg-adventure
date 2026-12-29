func _ready() -> void:
    _world()
    _island()

    # Hanya gunung yang dipertahankan.
    _mountain()

    # Sistem permainan tetap aktif.
    _ship()
    _player()
    _chest()
    _camera()
    _load_progress()
    _ui()

    _status("Selamat datang di Ocean Egg Adventure 0.6.8!")