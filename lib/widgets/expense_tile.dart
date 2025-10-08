import 'package:flutter/material.dart';
import '../models/transaction_model.dart';
import '../utils/constants.dart';

class ExpenseTile extends StatelessWidget {
  final TransactionModel txn;
  final VoidCallback? onDelete;
  final VoidCallback? onTap;
  const ExpenseTile({super.key, required this.txn, this.onDelete, this.onTap});

  @override
  Widget build(BuildContext context) {
    final isIncome = txn.amount > 0;
    final sign = isIncome ? '+' : '-';
    final color = isIncome ? AppColors.income : AppColors.expense;
    return Card(
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: AppColors.accent,
          child: const Icon(Icons.payments, color: Colors.black),
        ),
        title: Text(txn.title),
        subtitle: Text(
          '${txn.category} • ${txn.date.toLocal().toString().substring(0, 16)}',
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '$sign₹${txn.amount.abs().toStringAsFixed(2)}',
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (onDelete != null)
              IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: onDelete,
              ),
          ],
        ),
      ),
    );
  }
}
