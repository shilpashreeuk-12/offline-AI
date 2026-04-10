import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import 'home_screen.dart';
import 'teacher_home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({Key? key}) : super(key: key);

  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  final _auth = AuthService();
  
  bool _isRegister = false;
  String _selectedRole = 'student';
  bool _loading = false;

  void _submit() async {
    setState(() => _loading = true);
    if (_isRegister) {
      final ok = await _auth.register(_username.text, _password.text, _name.text, _selectedRole);
      setState(() => _loading = false);
      if (ok) {
        setState(() => _isRegister = false);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Success! Please Login.")));
      }
    } else {
      final data = await _auth.login(_username.text, _password.text);
      setState(() => _loading = false);
      if (data != null) {
        Widget next = data['role'] == 'teacher' ? const TeacherHomeScreen() : const HomeScreen();
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => next));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Auth Failed")));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.teal[800],
      body: Center(
        child: Container(
          width: 350,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text("Vidyodaya Hub", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.teal[900])),
              const SizedBox(height: 20),
              if (_isRegister) ...[
                TextField(controller: _name, decoration: const InputDecoration(labelText: "Full Name")),
                DropdownButton<String>(
                  value: _selectedRole,
                  isExpanded: true,
                  items: ['student', 'teacher'].map((r) => DropdownMenuItem(value: r, child: Text(r.toUpperCase()))).toList(),
                  onChanged: (v) => setState(() => _selectedRole = v!),
                )
              ],
              TextField(controller: _username, decoration: const InputDecoration(labelText: "Username")),
              TextField(controller: _password, obscureText: true, decoration: const InputDecoration(labelText: "Password")),
              const SizedBox(height: 20),
              _loading ? const CircularProgressIndicator() : ElevatedButton(
                onPressed: _submit,
                style: ElevatedButton.styleFrom(backgroundColor: Colors.teal[700], minimumSize: const Size(double.infinity, 45)),
                child: Text(_isRegister ? "REGISTER" : "LOGIN", style: const TextStyle(color: Colors.white)),
              ),
              TextButton(
                onPressed: () => setState(() => _isRegister = !_isRegister),
                child: Text(_isRegister ? "Already have account? Login" : "New? Create Account"),
              )
            ],
          ),
        ),
      ),
    );
  }
}
