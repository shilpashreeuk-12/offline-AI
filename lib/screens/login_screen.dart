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
    if (_username.text.isEmpty || _password.text.isEmpty) {
       ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please fill all fields")));
       return;
    }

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
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Authentication Failed")));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.teal[900]!, Colors.teal[700]!, Colors.blueGrey[900]!],
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            child: Column(
              children: [
                const Icon(Icons.school, size: 80, color: Colors.white),
                const SizedBox(height: 10),
                const Text(
                  "VIDYODAYA",
                  style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 4),
                ),
                const Text(
                  "OFFLINE LEARNING HUB",
                  style: TextStyle(fontSize: 12, color: Colors.white70, letterSpacing: 2),
                ),
                const SizedBox(height: 40),
                Container(
                  width: 350,
                  padding: const EdgeInsets.all(30),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.9),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 10))
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _isRegister ? "CREATE ACCOUNT" : "WELCOME BACK",
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.teal[900]),
                      ),
                      const SizedBox(height: 25),
                      if (_isRegister) ...[
                        _buildField(_name, "Full Name", Icons.person_outline),
                        const SizedBox(height: 15),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: _selectedRole,
                              isExpanded: true,
                              items: ['student', 'teacher']
                                  .map((r) => DropdownMenuItem(value: r, child: Text(r.toUpperCase())))
                                  .toList(),
                              onChanged: (v) => setState(() => _selectedRole = v!),
                            ),
                          ),
                        ),
                        const SizedBox(height: 15),
                      ],
                      _buildField(_username, "Username", Icons.alternate_email),
                      const SizedBox(height: 15),
                      _buildField(_password, "Password", Icons.lock_outline, obscure: true),
                      const SizedBox(height: 30),
                      _loading
                          ? const CircularProgressIndicator()
                          : ElevatedButton(
                              onPressed: _submit,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.teal[700],
                                foregroundColor: Colors.white,
                                minimumSize: const Size(double.infinity, 55),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                elevation: 5,
                              ),
                              child: Text(_isRegister ? "REGISTER NOW" : "LOGIN TO HUB", style: const TextStyle(fontWeight: FontWeight.bold)),
                            ),
                      const SizedBox(height: 15),
                      TextButton(
                        onPressed: () => setState(() => _isRegister = !_isRegister),
                        child: Text(
                          _isRegister ? "Already have an account? Login" : "Don't have an account? Register",
                          style: TextStyle(color: Colors.teal[900], fontWeight: FontWeight.w600),
                        ),
                      )
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildField(TextEditingController controller, String label, IconData icon, {bool obscure = false}) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: Colors.teal[700]),
        filled: true,
        fillColor: Colors.grey[100],
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.teal[700]!, width: 2)),
      ),
    );
  }
}
