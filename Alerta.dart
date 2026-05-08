import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:vibration/vibration.dart';
import 'package:intl/intl.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MaterialApp(
    debugShowCheckedModeBanner: false,
    home: AntiFurtoSystem(),
  ));
}

class AntiFurtoSystem extends StatefulWidget {
  const AntiFurtoSystem({super.key});

  @override
  State<AntiFurtoSystem> createState() => _AntiFurtoSystemState();
}

class _AntiFurtoSystemState extends State<AntiFurtoSystem> {
  String _statusPermissao = "Aguardando...";
  String _alertaStatus = "Sistema Inativo";
  final List<String> _historico = [];
  
  double x = 12.0; 
  DateTime? _ultimoAlerta;
  final int _intervaloBloqueio = 10;

  final FlutterLocalNotificationsPlugin _notificacoes = FlutterLocalNotificationsPlugin();

  @override
  void initState() {
    super.initState();
    _initNotificacoes();
  }

  Future<void> _initNotificacoes() async {
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: android);
    await _notificacoes.initialize(settings);
  }

  Future<void> _dispararAlerta() async {
    final agora = DateTime.now();
    
    if (_ultimoAlerta == null || agora.difference(_ultimoAlerta!).inSeconds >= _intervaloBloqueio) {
      _ultimoAlerta = agora;
      String horaFormatada = DateFormat('HH:mm:ss').format(agora);

      // 1. Vibrar
      bool? hasVibrator = await Vibration.hasVibrator();
      if (hasVibrator == true) {
        Vibration.vibrate(duration: 1000);
      }

      // 2. Notificar
      const androidDetails = AndroidNotificationDetails(
        'anti_furto_channel',
        'Alertas de Segurança',
        importance: Importance.max,
        priority: Priority.high,
        fullScreenIntent: true,
      );
      
      await _notificacoes.show(
        1, 
        '🚨 ALERTA DE MOVIMENTO', 
        'Movimento detectado às $horaFormatada', 
        const NotificationDetails(android: androidDetails)
      );

      // 3. Registrar Horário e Atualizar Tela
      setState(() {
        _alertaStatus = "MOVIMENTO DETECTADO!";
        _historico.insert(0, "Evento registrado: $horaFormatada");
      });
    }
  }

  Future<void> _ativarSistema() async {
    Map<Permission, PermissionStatus> statuses = await [
      Permission.camera,
      Permission.notification,
    ].request();

    setState(() {
      if (statuses[Permission.camera]!.isGranted) {
        _statusPermissao = "Sistema Protegido";
        if (x > 8) _dispararAlerta();
      } else {
        _statusPermissao = "Permissão Negada";
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Mini Anti-Furto"),
        backgroundColor: Colors.red[900],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Card(
              child: ListTile(
                leading: Icon(Icons.security, color: x > 8 ? Colors.red : Colors.green),
                title: Text("Status: $_statusPermissao"),
                subtitle: Text(_alertaStatus),
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _ativarSistema,
              icon: const Icon(Icons.lock_open),
              label: const Text("Ativar Sistema / Testar Sensor"),
              style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
            ),
            const Divider(height: 40),
            const Text("LOG DE EVENTOS", style: TextStyle(fontWeight: FontWeight.bold)),
            Expanded(
              child: ListView.builder(
                itemCount: _historico.length,
                itemBuilder: (context, index) => ListTile(
                  dense: true,
                  leading: const Icon(Icons.access_time, size: 20),
                  title: Text(_historico[index]),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
