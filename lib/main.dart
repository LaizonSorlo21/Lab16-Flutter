import 'package:flutter/material.dart';

import 'package:lab16/models/reservation.dart';
import 'package:lab16/services/reservation_service.dart';

void main() {
  runApp(const EventReservationsApp());
}

class EventReservationsApp extends StatelessWidget {
  const EventReservationsApp({super.key, ReservationService? service})
    : _service = service;

  final ReservationService? _service;

  @override
  Widget build(BuildContext context) {
    const seedColor = Color(0xFF2563EB);

    return MaterialApp(
      title: 'Reservas de Eventos',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: seedColor,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF6F8FC),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFD7DEEA)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFD7DEEA)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: seedColor, width: 1.6),
          ),
        ),
      ),
      home: ReservationHomePage(service: _service ?? ReservationService()),
    );
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) => const EventReservationsApp();
}

class ReservationHomePage extends StatefulWidget {
  const ReservationHomePage({super.key, required this.service});

  final ReservationService service;

  @override
  State<ReservationHomePage> createState() => _ReservationHomePageState();
}

class _ReservationHomePageState extends State<ReservationHomePage> {
  final _formKey = GlobalKey<FormState>();
  final _eventNameController = TextEditingController();
  final _peopleController = TextEditingController(text: '1');

  List<Reservation> _reservations = [];
  Reservation? _editingReservation;
  ReservationStatus _selectedStatus = ReservationStatus.pending;
  DateTime? _selectedDate;
  bool _isLoading = true;
  bool _isSaving = false;
  String? _notice;

  @override
  void initState() {
    super.initState();
    _loadReservations();
  }

  @override
  void dispose() {
    _eventNameController.dispose();
    _peopleController.dispose();
    super.dispose();
  }

  Future<void> _loadReservations() async {
    setState(() {
      _isLoading = true;
      _notice = null;
    });

    final result = await widget.service.getReservations();
    if (!mounted) {
      return;
    }

    setState(() {
      _reservations = result.reservations;
      _notice = result.message;
      _isLoading = false;
    });
  }

  Future<void> _saveReservation() async {
    if (!_formKey.currentState!.validate() || _selectedDate == null) {
      if (_selectedDate == null) {
        _showSnackBar('Selecciona una fecha para la reserva.');
      }
      return;
    }

    final reservation = Reservation(
      id: _editingReservation?.id ?? DateTime.now().millisecondsSinceEpoch,
      eventName: _eventNameController.text.trim(),
      eventDate: _selectedDate!,
      peopleCount: int.parse(_peopleController.text.trim()),
      status: _selectedStatus,
    );

    final isEditing = _editingReservation != null;

    setState(() => _isSaving = true);

    try {
      final saved = isEditing
          ? await widget.service.updateReservation(reservation)
          : await widget.service.createReservation(reservation);

      final updated = _upsertReservation(saved);
      await widget.service.saveLocalReservations(updated);

      if (!mounted) {
        return;
      }
      setState(() {
        _reservations = updated;
        _isSaving = false;
        _notice = null;
      });
      _clearForm();
      _showSnackBar(isEditing ? 'Reserva actualizada.' : 'Reserva creada.');
    } on ReservationApiException catch (error) {
      final updated = _upsertReservation(reservation);
      await widget.service.saveLocalReservations(updated);

      if (!mounted) {
        return;
      }
      setState(() {
        _reservations = updated;
        _isSaving = false;
        _notice = error.message;
      });
      _clearForm();
      _showSnackBar('API no disponible. Se guardó una copia local.');
    }
  }

  Future<void> _deleteReservation(Reservation reservation) async {
    final previous = List<Reservation>.from(_reservations);
    final updated = previous
        .where((item) => item.id != reservation.id)
        .toList();

    setState(() => _reservations = updated);
    await widget.service.saveLocalReservations(updated);

    try {
      await widget.service.deleteReservation(reservation.id);
      _showSnackBar('Reserva eliminada.');
    } on ReservationApiException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _notice = error.message);
      _showSnackBar('Eliminada localmente. La API no respondió.');
    }
  }

  List<Reservation> _upsertReservation(Reservation reservation) {
    final items = List<Reservation>.from(_reservations)
      ..removeWhere((item) => item.id == reservation.id)
      ..insert(0, reservation);
    return items;
  }

  void _startEditing(Reservation reservation) {
    setState(() {
      _editingReservation = reservation;
      _eventNameController.text = reservation.eventName;
      _peopleController.text = reservation.peopleCount.toString();
      _selectedDate = reservation.eventDate;
      _selectedStatus = reservation.status;
    });
  }

  void _clearForm() {
    setState(() {
      _editingReservation = null;
      _eventNameController.clear();
      _peopleController.text = '1';
      _selectedDate = null;
      _selectedStatus = ReservationStatus.pending;
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 8),
    );

    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  void _showSnackBar(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 920;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reservas de Eventos'),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Actualizar',
            onPressed: _isLoading ? null : _loadReservations,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadReservations,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              _Header(reservationCount: _reservations.length),
              const SizedBox(height: 16),
              if (_notice != null) ...[
                _NoticeBanner(message: _notice!),
                const SizedBox(height: 16),
              ],
              if (isWide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(width: 390, child: _buildFormPanel()),
                    const SizedBox(width: 16),
                    Expanded(child: _buildSummaryPanel()),
                  ],
                )
              else ...[
                _buildFormPanel(),
                const SizedBox(height: 16),
                _buildSummaryPanel(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFormPanel() {
    return _Panel(
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    _editingReservation == null
                        ? 'Registrar reserva'
                        : 'Editar reserva',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (_editingReservation != null)
                  IconButton(
                    tooltip: 'Cancelar edición',
                    onPressed: _isSaving ? null : _clearForm,
                    icon: const Icon(Icons.close_rounded),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            TextFormField(
              controller: _eventNameController,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Nombre del evento',
                prefixIcon: Icon(Icons.celebration_outlined),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Ingresa el nombre del evento.';
                }
                if (value.trim().length < 3) {
                  return 'Usa al menos 3 caracteres.';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: _pickDate,
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Fecha',
                  prefixIcon: Icon(Icons.calendar_month_outlined),
                ),
                child: Text(
                  _selectedDate == null
                      ? 'Seleccionar fecha'
                      : _formatDate(_selectedDate!),
                  style: TextStyle(
                    color: _selectedDate == null
                        ? Colors.black54
                        : Colors.black87,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _peopleController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Número de personas',
                prefixIcon: Icon(Icons.groups_2_outlined),
              ),
              validator: (value) {
                final people = int.tryParse(value?.trim() ?? '');
                if (people == null) {
                  return 'Ingresa un número válido.';
                }
                if (people < 1) {
                  return 'Debe haber al menos una persona.';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<ReservationStatus>(
              initialValue: _selectedStatus,
              decoration: const InputDecoration(
                labelText: 'Estado',
                prefixIcon: Icon(Icons.flag_outlined),
              ),
              items: ReservationStatus.values
                  .map(
                    (status) => DropdownMenuItem(
                      value: status,
                      child: Text(status.label),
                    ),
                  )
                  .toList(),
              onChanged: _isSaving
                  ? null
                  : (value) {
                      if (value != null) {
                        setState(() => _selectedStatus = value);
                      }
                    },
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: _isSaving ? null : _saveReservation,
              icon: _isSaving
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(
                      _editingReservation == null
                          ? Icons.add_circle_outline_rounded
                          : Icons.save_outlined,
                    ),
              label: Text(
                _editingReservation == null
                    ? 'Crear reserva'
                    : 'Guardar cambios',
              ),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryPanel() {
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Resumen de reservas',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              Chip(
                avatar: const Icon(Icons.event_available_outlined, size: 18),
                label: Text('${_reservations.length} reservas'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 42),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_reservations.isEmpty)
            const _EmptyState()
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 680;
                return Column(
                  children: _reservations
                      .map(
                        (reservation) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: compact
                              ? _ReservationTile(
                                  reservation: reservation,
                                  onEdit: () => _startEditing(reservation),
                                  onDelete: () =>
                                      _deleteReservation(reservation),
                                )
                              : _ReservationRow(
                                  reservation: reservation,
                                  onEdit: () => _startEditing(reservation),
                                  onDelete: () =>
                                      _deleteReservation(reservation),
                                ),
                        ),
                      )
                      .toList(),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.reservationCount});

  final int reservationCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1D4ED8), Color(0xFF0891B2)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1D4ED8).withValues(alpha: 0.18),
            blurRadius: 22,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Gestión profesional de reservas',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Registra, organiza y controla eventos desde una API con respaldo local.',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Colors.white.withValues(alpha: 0.86),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          _MetricPill(value: reservationCount.toString(), label: 'activas'),
        ],
      ),
    );
  }
}

class _MetricPill extends StatelessWidget {
  const _MetricPill({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w900,
            ),
          ),
          Text(label, style: const TextStyle(color: Colors.white70)),
        ],
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE3E8F2)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F0F172A),
            blurRadius: 18,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _NoticeBanner extends StatelessWidget {
  const _NoticeBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline_rounded, color: Color(0xFFB45309)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: Color(0xFF92400E),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReservationRow extends StatelessWidget {
  const _ReservationRow({
    required this.reservation,
    required this.onEdit,
    required this.onDelete,
  });

  final Reservation reservation;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _itemDecoration,
      child: Row(
        children: [
          Expanded(flex: 3, child: _ReservationTitle(reservation: reservation)),
          Expanded(child: Text(_formatDate(reservation.eventDate))),
          Expanded(child: Text('${reservation.peopleCount} personas')),
          _StatusChip(status: reservation.status),
          const SizedBox(width: 8),
          _ActionButtons(onEdit: onEdit, onDelete: onDelete),
        ],
      ),
    );
  }
}

class _ReservationTile extends StatelessWidget {
  const _ReservationTile({
    required this.reservation,
    required this.onEdit,
    required this.onDelete,
  });

  final Reservation reservation;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _itemDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _ReservationTitle(reservation: reservation)),
              _ActionButtons(onEdit: onEdit, onDelete: onDelete),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _InfoPill(
                icon: Icons.calendar_today_outlined,
                label: _formatDate(reservation.eventDate),
              ),
              _InfoPill(
                icon: Icons.groups_2_outlined,
                label: '${reservation.peopleCount} personas',
              ),
              _StatusChip(status: reservation.status),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReservationTitle extends StatelessWidget {
  const _ReservationTitle({required this.reservation});

  final Reservation reservation;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: const Color(0xFFEFF6FF),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.event_note_outlined,
            color: Color(0xFF2563EB),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            reservation.eventName,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final ReservationStatus status;

  @override
  Widget build(BuildContext context) {
    final color = _statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        status.label,
        style: TextStyle(color: color, fontWeight: FontWeight.w800),
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  const _InfoPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: const Color(0xFF64748B)),
        const SizedBox(width: 6),
        Text(label),
      ],
    );
  }
}

class _ActionButtons extends StatelessWidget {
  const _ActionButtons({required this.onEdit, required this.onDelete});

  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Editar',
          onPressed: onEdit,
          icon: const Icon(Icons.edit_outlined),
        ),
        IconButton(
          tooltip: 'Eliminar',
          onPressed: onDelete,
          icon: const Icon(Icons.delete_outline_rounded),
        ),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 38, horizontal: 16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          Icon(
            Icons.event_busy_outlined,
            size: 42,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 10),
          Text(
            'Aún no hay reservas registradas',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          const Text('Crea la primera reserva desde el formulario.'),
        ],
      ),
    );
  }
}

BoxDecoration get _itemDecoration => BoxDecoration(
  color: const Color(0xFFF8FAFC),
  borderRadius: BorderRadius.circular(16),
  border: Border.all(color: const Color(0xFFE2E8F0)),
);

Color _statusColor(ReservationStatus status) {
  switch (status) {
    case ReservationStatus.confirmed:
      return const Color(0xFF15803D);
    case ReservationStatus.cancelled:
      return const Color(0xFFDC2626);
    case ReservationStatus.pending:
      return const Color(0xFFD97706);
  }
}

String _formatDate(DateTime date) {
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  return '$day/$month/${date.year}';
}
