import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../entities/movie.dart';
import '../providers/movie_provider.dart';

class MovieFormScreen extends ConsumerStatefulWidget {
  final Movie? movieToEdit;

  const MovieFormScreen({super.key, this.movieToEdit});

  @override
  ConsumerState<MovieFormScreen> createState() => _MovieFormScreenState();
}

class _MovieFormScreenState extends ConsumerState<MovieFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _directorController;
  late TextEditingController _yearController;
  late TextEditingController _genreController;
  late TextEditingController _ratingController;
  late TextEditingController _imageUrlController;
  late TextEditingController _descriptionController;

  bool _isSaving = false;

  bool get _isEditing => widget.movieToEdit != null;

  @override
  void initState() {
    super.initState();
    final movie = widget.movieToEdit;
    _titleController = TextEditingController(text: movie?.title ?? '');
    _directorController = TextEditingController(text: movie?.director ?? '');
    _yearController = TextEditingController(
      text: movie != null ? movie.year.toString() : '',
    );
    _genreController = TextEditingController(text: movie?.genre ?? '');
    _ratingController = TextEditingController(
      text: movie != null ? movie.rating.toString() : '8.0',
    );
    _imageUrlController = TextEditingController(text: movie?.imageUrl ?? '');
    _descriptionController = TextEditingController(
      text: movie?.description ?? '',
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _directorController.dispose();
    _yearController.dispose();
    _genreController.dispose();
    _ratingController.dispose();
    _imageUrlController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _saveMovie() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      final title = _titleController.text.trim();
      final director = _directorController.text.trim();
      final year =
          int.tryParse(_yearController.text.trim()) ?? DateTime.now().year;
      final genre = _genreController.text.trim();
      final rating = double.tryParse(_ratingController.text.trim()) ?? 0.0;
      final imageUrl = _imageUrlController.text.trim();
      final description = _descriptionController.text.trim();

      if (_isEditing) {
        final updatedMovie = widget.movieToEdit!.copyWith(
          title: title,
          director: director,
          year: year,
          genre: genre,
          rating: rating,
          imageUrl: imageUrl,
          description: description,
        );
        await ref.read(movieProvider.notifier).updateMovie(updatedMovie);
      } else {
        final newMovie = Movie(
          id: const Uuid().v4(),
          title: title,
          director: director,
          year: year,
          genre: genre,
          rating: rating,
          imageUrl: imageUrl,
          description: description,
          disabled: false,
        );
        await ref.read(movieProvider.notifier).addMovie(newMovie);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isEditing
                  ? 'Película "$title" actualizada exitosamente'
                  : 'Película "$title" agregada exitosamente',
            ),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al guardar la película: $e'),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Editar Película' : 'Nueva Película'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Título
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Título de la película',
                  prefixIcon: Icon(Icons.movie_creation_outlined),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'El título es obligatorio';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Director
              TextFormField(
                controller: _directorController,
                decoration: const InputDecoration(
                  labelText: 'Director',
                  prefixIcon: Icon(Icons.person_outline),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'El director es obligatorio';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Fila con Año y Calificación
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _yearController,
                      decoration: const InputDecoration(
                        labelText: 'Año de estreno',
                        prefixIcon: Icon(Icons.calendar_today_outlined),
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.number,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Obligatorio';
                        }
                        final parsed = int.tryParse(value.trim());
                        if (parsed == null || parsed < 1888 || parsed > 2100) {
                          return 'Año inválido';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _ratingController,
                      decoration: const InputDecoration(
                        labelText: 'Calificación (0 - 10)',
                        prefixIcon: Icon(Icons.star_outline),
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Obligatorio';
                        }
                        final parsed = double.tryParse(value.trim());
                        if (parsed == null || parsed < 0.0 || parsed > 10.0) {
                          return 'Entre 0 y 10';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Género
              TextFormField(
                controller: _genreController,
                decoration: const InputDecoration(
                  labelText: 'Género (ej. Acción, Drama, Comedia)',
                  prefixIcon: Icon(Icons.category_outlined),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'El género es obligatorio';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // URL de la imagen
              TextFormField(
                controller: _imageUrlController,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  labelText: 'URL de la imagen',
                  hintText: 'https://ejemplo.com/poster.jpg',
                  prefixIcon: Icon(Icons.link),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'La URL de la imagen es obligatoria';
                  }
                  final uri = Uri.tryParse(value.trim());
                  if (uri == null ||
                      (!uri.isScheme('http') && !uri.isScheme('https')) ||
                      uri.host.isEmpty) {
                    return 'Ingresa una URL válida (http:// o https://)';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Descripción / Sinopsis
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Descripción / Sinopsis',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(),
                ),
                maxLines: 4,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'La descripción es obligatoria';
                  }
                  if (value.trim().length < 10) {
                    return 'Ingresa una descripción de al menos 10 caracteres';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 28),

              // Botón Guardar
              ElevatedButton.icon(
                onPressed: _isSaving ? null : _saveMovie,
                icon: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.save),
                label: Text(
                  _isSaving
                      ? 'Guardando...'
                      : (_isEditing ? 'Guardar Cambios' : 'Registrar Película'),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  backgroundColor: Colors.deepPurple,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
