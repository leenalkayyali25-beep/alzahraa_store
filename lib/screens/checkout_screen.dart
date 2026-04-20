import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../providers/cart_provider.dart';
import '../services/auth_service.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _auth = AuthService();
  
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _addressController = TextEditingController();
  final _notesController = TextEditingController();
  
  String? _selectedCity;
  String? _selectedShippingCity;
  
  bool _sameAsBilling = true;
  int _shippingMethod = 1;
  String _paymentMethod = 'cod';
  
  final _shippingNameController = TextEditingController();
  final _shippingPhoneController = TextEditingController();
  final _shippingAddressController = TextEditingController();

  final List<String> _syrianCities = [
    'دمشق', 'ريف دمشق', 'حلب', 'حمص', 'حماة', 'اللاذقية', 'طرطوس', 'إدلب', 'دير الزور', 'الرقة', 'الحسكة', 'درعا', 'السويداء', 'القنيطرة'
  ];

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }

  Future<void> _loadUserProfile() async {
    try {
      final profile = await _auth.getProfile();
      final data = profile['data'] ?? profile;
      setState(() {
        _nameController.text = data['name'] ?? '';
        _phoneController.text = data['phone'] ?? '';
        _emailController.text = data['email'] ?? '';
      });
    } catch (e) {
      debugPrint('Error loading profile: $e');
    }
  }

  Future<void> _submitOrder() async {
    if (!_formKey.currentState!.validate()) return;

    final cartProvider = Provider.of<CartProvider>(context, listen: false);
    
    final Map<String, dynamic> checkoutData = {
      "billing_name": _nameController.text,
      "billing_phone": _phoneController.text,
      "billing_email": _emailController.text,
      "billing_address": _addressController.text,
      "billing_city": _selectedCity,
      "same_as_billing": _sameAsBilling,
      "shipping_method": _shippingMethod,
      "customer_notes": _notesController.text,
      "payment_method": _paymentMethod,
    };

    if (!_sameAsBilling) {
      checkoutData.addAll({
        "shipping_name": _shippingNameController.text,
        "shipping_phone": _shippingPhoneController.text,
        "shipping_address": _shippingAddressController.text,
        "shipping_city": _selectedShippingCity,
      });
    }

    setState(() => _isLoading = true);
    try {
      final result = await cartProvider.checkout(checkoutData);
      if (mounted) {
        _showSuccessDialog(result['message'] ?? 'تم إرسال طلبك بنجاح');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('فشل إرسال الطلب: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showSuccessDialog(String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Icon(Icons.check_circle, color: Colors.green, size: 60),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('تم الطلب بنجاح', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                Navigator.of(context).popUntil((route) => route.isFirst);
              },
              child: const Text('العودة للرئيسية'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text('إتمام الطلب', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionTitle('بيانات الفواتير'),
                    _buildCard([
                      _buildTextField(_nameController, 'الاسم الكامل', Icons.person_outline),
                      _buildTextField(_phoneController, 'رقم الهاتف', Icons.phone_android_outlined, keyboardType: TextInputType.phone),
                      _buildTextField(_emailController, 'البريد الإلكتروني', Icons.email_outlined, keyboardType: TextInputType.emailAddress),
                      _buildCityDropdown(
                        value: _selectedCity,
                        onChanged: (val) => setState(() => _selectedCity = val),
                        label: 'المدينة / المحافظة',
                      ),
                      _buildTextField(_addressController, 'العنوان بالتفصيل (شارع، بناية...)', Icons.location_on_outlined),
                    ]),

                    const SizedBox(height: 16),

                    _buildCard([
                      SwitchListTile(
                        title: const Text('عنوان الشحن هو نفس عنوان الفواتير', style: TextStyle(fontWeight: FontWeight.w600)),
                        value: _sameAsBilling,
                        onChanged: (val) => setState(() => _sameAsBilling = val),
                        activeColor: Colors.red[700],
                        contentPadding: EdgeInsets.zero,
                      ),
                      if (!_sameAsBilling) ...[
                        const SizedBox(height: 8),
                        _buildSectionTitle('بيانات الشحن'),
                        _buildTextField(_shippingNameController, 'اسم المستلم', Icons.person_outline),
                        _buildTextField(_shippingPhoneController, 'رقم هاتف المستلم', Icons.phone_android_outlined, keyboardType: TextInputType.phone),
                        _buildCityDropdown(
                          value: _selectedShippingCity,
                          onChanged: (val) => setState(() => _selectedShippingCity = val),
                          label: 'مدينة الشحن',
                        ),
                        _buildTextField(_shippingAddressController, 'عنوان الشحن بالتفصيل', Icons.location_on_outlined),
                      ],
                    ]),

                    const SizedBox(height: 16),
                    _buildSectionTitle('طريقة الشحن'),
                    _buildCard([
                      RadioListTile<int>(
                        title: const Text('توصيل عادي', style: TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: const Text('يستغرق من 3 إلى 5 أيام عمل'),
                        secondary: const Icon(Icons.local_shipping_outlined),
                        value: 1,
                        groupValue: _shippingMethod,
                        onChanged: (val) => setState(() => _shippingMethod = val!),
                        activeColor: Colors.red[700],
                        contentPadding: EdgeInsets.zero,
                      ),
                    ]),

                    const SizedBox(height: 16),
                    _buildSectionTitle('طريقة الدفع'),
                    _buildCard([
                      RadioListTile<String>(
                        title: const Text('الدفع عند الاستلام', style: TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: const Text('ادفع نقداً عند استلام طلبك'),
                        secondary: const Icon(Icons.payments_outlined),
                        value: 'cod',
                        groupValue: _paymentMethod,
                        onChanged: (val) => setState(() => _paymentMethod = val!),
                        activeColor: Colors.red[700],
                        contentPadding: EdgeInsets.zero,
                      ),
                    ]),

                    const SizedBox(height: 16),
                    _buildSectionTitle('ملاحظات الطلب (اختياري)'),
                    _buildCard([
                      TextFormField(
                        controller: _notesController,
                        maxLines: 3,
                        decoration: InputDecoration(
                          hintText: 'اكتب هنا أي ملاحظات إضافية حول طلبك...',
                          hintStyle:TextStyle(fontSize: 16),
                          border: InputBorder.none,
                          focusedBorder: InputBorder.none,
                        ),
                      ),
                    ]),

                    const SizedBox(height: 32),
                    SizedBox(
                      width: double.infinity,
                      height: 55,
                      child: ElevatedButton(
                        onPressed: _submitOrder,
                        style: ElevatedButton.styleFrom(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          elevation: 2,
                        ),
                        child: const Text('تأكيد وإرسال الطلب', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      ),
                    ),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, right: 4),
      child: Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppTheme.primaryDark)),
    );
  }

  Widget _buildCard(List<Widget> children) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children,
        ),
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label, IconData icon, {TextInputType? keyboardType}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, size: 22),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.shade300)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.shade400, width: 1.5)), // لون فضي عند التحديد
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        ),
        validator: (v) => v == null || v.isEmpty ? 'هذا الحقل مطلوب' : null,
      ),
    );
  }

  Widget _buildCityDropdown({required String? value, required Function(String?) onChanged, required String label}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: DropdownButtonFormField<String>(
        value: value,
        items: _syrianCities.map((city) => DropdownMenuItem(value: city, child: Text(city))).toList(),
        onChanged: onChanged,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: const Icon(Icons.location_city_outlined, size: 22),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.shade300)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.shade400, width: 1.5)), // لون فضي عند التحديد
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        ),
        validator: (v) => v == null || v.isEmpty ? 'يرجى اختيار المدينة' : null,
      ),
    );
  }
}
