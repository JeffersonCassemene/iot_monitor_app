import 'package:flutter/material.dart';
import '../services/pin_service.dart';
import '../design_system/app_colors.dart';

class PinScreen extends StatefulWidget {
  final bool isSetup;

  const PinScreen({super.key, this.isSetup = false});

  @override
  State<PinScreen> createState() => _PinScreenState();
}

class _PinScreenState extends State<PinScreen> {
  final _pinService = PinService();
  String _pin = '';
  String _confirmPin = '';
  bool _isConfirming = false;
  String _error = '';

  void _onNumberPressed(String number) {
    setState(() {
      _error = '';
      if (widget.isSetup) {
        if (!_isConfirming) {
          if (_pin.length < 4) {
            _pin += number;
            if (_pin.length == 4) {
              _isConfirming = true;
            }
          }
        } else {
          if (_confirmPin.length < 4) {
            _confirmPin += number;
            if (_confirmPin.length == 4) {
              _setupPin();
            }
          }
        }
      } else {
        if (_pin.length < 4) {
          _pin += number;
          if (_pin.length == 4) {
            _validatePin();
          }
        }
      }
    });
  }

  void _onDeletePressed() {
    setState(() {
      _error = '';
      if (widget.isSetup) {
        if (_isConfirming && _confirmPin.isNotEmpty) {
          _confirmPin = _confirmPin.substring(0, _confirmPin.length - 1);
        } else if (!_isConfirming && _pin.isNotEmpty) {
          _pin = _pin.substring(0, _pin.length - 1);
        }
      } else {
        if (_pin.isNotEmpty) {
          _pin = _pin.substring(0, _pin.length - 1);
        }
      }
    });
  }

  Future<void> _setupPin() async {
    if (_pin == _confirmPin) {
      await _pinService.setPin(_pin);
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } else {
      setState(() {
        _error = 'PINs nÀo coincidem';
        _pin = '';
        _confirmPin = '';
        _isConfirming = false;
      });
    }
  }

  Future<void> _validatePin() async {
    final isValid = await _pinService.validatePin(_pin);
    if (isValid) {
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } else {
      setState(() {
        _error = 'PIN incorreto';
        _pin = '';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    String title = widget.isSetup
        ? (_isConfirming ? 'Confirme o PIN' : 'Criar PIN')
        : 'Digite o PIN';

    String currentPin = widget.isSetup
        ? (_isConfirming ? _confirmPin : _pin)
        : _pin;

    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.lock_outline,
                size: 64,
                color: AppColors.primary,
              ),
              const SizedBox(height: 24),
              Text(
                title,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 48),
              
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  4,
                  (index) => Container(
                    margin: const EdgeInsets.symmetric(horizontal: 12),
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: index < currentPin.length
                          ? AppColors.primary
                          : AppColors.cardBackground,
                    ),
                  ),
                ),
              ),
              
              if (_error.isNotEmpty) ...[
                const SizedBox(height: 24),
                Text(
                  _error,
                  style: TextStyle(
                    color: AppColors.error,
                    fontSize: 16,
                  ),
                ),
              ],
              
              const SizedBox(height: 48),
              
              GridView.count(
                shrinkWrap: true,
                crossAxisCount: 3,
                mainAxisSpacing: 16,
                crossAxisSpacing: 16,
                children: [
                  for (var i = 1; i <= 9; i++)
                    _buildNumberButton(i.toString()),
                  const SizedBox.shrink(),
                  _buildNumberButton('0'),
                  _buildDeleteButton(),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNumberButton(String number) {
    return ElevatedButton(
      onPressed: () => _onNumberPressed(number),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.cardBackground,
        foregroundColor: AppColors.textPrimary,
        shape: const CircleBorder(),
        padding: const EdgeInsets.all(24),
      ),
      child: Text(
        number,
        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildDeleteButton() {
    return ElevatedButton(
      onPressed: _onDeletePressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.cardBackground,
        foregroundColor: AppColors.textPrimary,
        shape: const CircleBorder(),
        padding: const EdgeInsets.all(24),
      ),
      child: const Icon(Icons.backspace_outlined, size: 24),
    );
  }
}


