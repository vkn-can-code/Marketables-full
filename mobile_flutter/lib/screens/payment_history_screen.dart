import 'package:flutter/material.dart';
import 'package:mobile_flutter/main.dart';

import 'package:provider/provider.dart';
import 'package:mobile_flutter/providers/app_state.dart';

class PaymentHistoryScreen extends StatefulWidget {
  @override
  _PaymentHistoryScreenState createState() => _PaymentHistoryScreenState();
}

class _PaymentHistoryScreenState extends State<PaymentHistoryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<AppState>(context, listen: false).fetchPayments();
    });
  }

  String _formatDate(String isoString) {
    try {
      final date = DateTime.parse(isoString);
      return '${date.month}/${date.day}/${date.year}';
    } catch (_) {
      return isoString;
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final payments = appState.paymentHistory ?? [];

    return Scaffold(
      backgroundColor: appBackground,
      appBar: AppBar(title: Text('Payment History'), backgroundColor: appBackground, elevation: 0),
      body: appState.isLoadingPayments
          ? Center(child: CircularProgressIndicator(color: appPrimary))
          : payments.isEmpty
              ? Center(child: Text('No payment history', style: TextStyle(color: appText.withOpacity(0.5))))
              : ListView.builder(
                  padding: EdgeInsets.all(24),
                  itemCount: payments.length,
                  itemBuilder: (context, index) {
                    final p = payments[index];
          return Card(
            color: appSurface,
            margin: EdgeInsets.only(bottom: 16),
            child: ListTile(
              leading: Icon(Icons.receipt, color: appPrimary),
              title: Text('Premium Plan', style: TextStyle(color: appText, fontWeight: FontWeight.bold)),
              subtitle: Text(_formatDate(p['createdAt']), style: TextStyle(color: appText.withOpacity(0.5))),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('\$49.99', style: TextStyle(color: appText, fontWeight: FontWeight.bold, fontSize: 16)),
                  Text(p['status'], style: TextStyle(color: p['status'] == 'active' ? Colors.green : Colors.orange, fontSize: 12)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
