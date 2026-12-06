/// @file pdf_service.dart
/// خدمة PDF — تطبيق Terzy.
/// توليد الفواتير وكشوف الحسابات والتقارير وطباعتها.
library;

import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../controllers/settings_controller.dart';
import '../models/order_model.dart';
import '../models/customer_model.dart';
import '../models/expense_model.dart';

/// مصنع مستندات PDF عربية (فواتير/كشوف/تقارير) بخط Arial مع بديل Amiri.
class PdfService {
  static final _fmt = NumberFormat('#,##0.00', 'en'); 
  
  static pw.Font? _font;
  static pw.Font? _fontBold;

  static Future<void> _initFonts() async {
    if (_font != null) return;
    
    try {
      final fontData = await rootBundle.load('assets/fonts/arial.ttf');
      final fontBoldData = await rootBundle.load('assets/fonts/arialbd.ttf');
      _font = pw.Font.ttf(fontData);
      _fontBold = pw.Font.ttf(fontBoldData);
    } catch (e) {
      // Emergency fallback if assets fail
      _font = await PdfGoogleFonts.amiriRegular();
      _fontBold = await PdfGoogleFonts.amiriBold();
    }
  }

  static Future<pw.Document> _createDocument() async {
    await _initFonts();
    return pw.Document(
      theme: pw.ThemeData.withFont(
        base: _font!,
        bold: _fontBold!,
      ),
    );
  }

  static pw.Widget _buildHeader() {
    final settings = Get.find<SettingsController>();
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        pw.Text(
          settings.headerText, 
          style: pw.TextStyle(font: _fontBold, fontSize: 24, color: PdfColors.teal800),
          textDirection: pw.TextDirection.rtl
        ),
        if (settings.shopPhone.value.isNotEmpty)
          pw.Text('هاتف: ${settings.shopPhone.value}', style: pw.TextStyle(font: _font, fontSize: 12), textDirection: pw.TextDirection.rtl),
        if (settings.shopAddress.value.isNotEmpty)
          pw.Text('العنوان: ${settings.shopAddress.value}', style: pw.TextStyle(font: _font, fontSize: 12), textDirection: pw.TextDirection.rtl),
        pw.Divider(color: PdfColors.grey400),
        pw.SizedBox(height: 10),
      ],
    );
  }

  static pw.Widget _buildFooter() {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        pw.Divider(color: PdfColors.grey400),
        pw.SizedBox(height: 5),
        pw.Text(
          'تم الإنشاء بواسطة نظام Terzy ✂️ لإدارة المشاغل والخياطين', 
          style: pw.TextStyle(font: _font, fontSize: 10, color: PdfColors.grey600),
          textDirection: pw.TextDirection.rtl
        ),
      ],
    );
  }

  static pw.Widget _buildTableCell(String text, {bool isHeader = false, pw.Font? font}) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(5),
      alignment: pw.Alignment.center,
      child: pw.Text(
        text,
        style: pw.TextStyle(
          font: font ?? (isHeader ? _fontBold : _font),
          fontSize: isHeader ? 10 : 9,
          color: isHeader ? PdfColors.white : PdfColors.black,
        ),
        textDirection: pw.TextDirection.rtl,
      ),
    );
  }

  // 1. Generate Order Invoice
  static Future<void> generateInvoice(Order order, List<OrderItem> items) async {
    final doc = await _createDocument();
    
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        textDirection: pw.TextDirection.rtl,
        build: (context) => pw.Directionality(
          textDirection: pw.TextDirection.rtl,
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              pw.Center(child: pw.Text('فاتورة طلب #${order.orderNumber}', style: pw.TextStyle(font: _fontBold, fontSize: 20), textDirection: pw.TextDirection.rtl)),
              pw.SizedBox(height: 20),
              
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('العميل: ${order.customerName ?? "غير محدد"}', style: pw.TextStyle(font: _fontBold), textDirection: pw.TextDirection.rtl),
                  pw.Text('تاريخ الاستلام: ${order.receiveDate.substring(0, 10)}', style: pw.TextStyle(font: _font), textDirection: pw.TextDirection.rtl),
                ],
              ),
              pw.SizedBox(height: 10),
              
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey300),
                columnWidths: {
                  0: const pw.FlexColumnWidth(3),
                  1: const pw.FlexColumnWidth(2),
                  2: const pw.FlexColumnWidth(3),
                  3: const pw.FlexColumnWidth(1),
                  4: const pw.FlexColumnWidth(2),
                  5: const pw.FlexColumnWidth(2),
                },
                children: [
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(color: PdfColors.teal),
                    children: [
                      _buildTableCell('القطعة', isHeader: true),
                      _buildTableCell('النوع', isHeader: true),
                      _buildTableCell('القياسات', isHeader: true),
                      _buildTableCell('العدد', isHeader: true),
                      _buildTableCell('السعر', isHeader: true),
                      _buildTableCell('الإجمالي', isHeader: true),
                    ],
                  ),
                  ...items.map((i) => pw.TableRow(
                    children: [
                      _buildTableCell(i.itemType),
                      _buildTableCell(i.alterationType),
                      _buildTableCell(i.measurements ?? '-'),
                      _buildTableCell('${i.quantity}'),
                      _buildTableCell(_fmt.format(i.price)),
                      _buildTableCell(_fmt.format(i.price * i.quantity)),
                    ],
                  )),
                ],
              ),
              pw.SizedBox(height: 20),
              
              pw.Container(
                alignment: pw.Alignment.centerLeft,
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('الإجمالي: ${_fmt.format(order.totalAmount)} ₪', style: pw.TextStyle(font: _font), textDirection: pw.TextDirection.rtl),
                    if (order.discount > 0) pw.Text('الخصم: ${_fmt.format(order.discount)} ₪', style: pw.TextStyle(font: _font), textDirection: pw.TextDirection.rtl),
                    pw.Text('الصافي: ${_fmt.format(order.netAmount)} ₪', style: pw.TextStyle(font: _fontBold), textDirection: pw.TextDirection.rtl),
                    pw.Text('المدفوع: ${_fmt.format(order.paidAmount)} ₪', style: pw.TextStyle(font: _font, color: PdfColors.green700), textDirection: pw.TextDirection.rtl),
                    pw.Text('المتبقي: ${_fmt.format(order.remainingAmount)} ₪', style: pw.TextStyle(font: _fontBold, color: PdfColors.red700), textDirection: pw.TextDirection.rtl),
                  ]
                ),
              ),
              pw.Spacer(),
              _buildFooter(),
            ],
          ),
        ),
      ),
    );
    
    await Printing.layoutPdf(onLayout: (format) async => doc.save(), name: 'Invoice_${order.orderNumber}.pdf');
  }

  // 2. Generate Statement
  static Future<void> generateStatement(Customer customer, List<Order> orders, Map<int, List<OrderItem>> itemsMap, String startDate, String endDate) async {
    final doc = await _createDocument();
    
    final totalNet = orders.fold(0.0, (s, o) => s + o.netAmount);
    final totalPaid = orders.fold(0.0, (s, o) => s + o.paidAmount);
    final totalRemaining = orders.fold(0.0, (s, o) => s + o.remainingAmount);

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        textDirection: pw.TextDirection.rtl,
        header: (context) => _buildHeader(),
        footer: (context) => _buildFooter(),
        build: (context) => [
          pw.Directionality(
            textDirection: pw.TextDirection.rtl,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Center(child: pw.Text('كشف حساب تفصيلي', style: pw.TextStyle(font: _fontBold, fontSize: 20), textDirection: pw.TextDirection.rtl)),
                pw.SizedBox(height: 10),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('العميل: ${customer.displayName}', style: pw.TextStyle(font: _fontBold), textDirection: pw.TextDirection.rtl),
                    pw.Text('رقم الهاتف: ${customer.phone}', style: pw.TextStyle(font: _font), textDirection: pw.TextDirection.rtl),
                  ],
                ),
                pw.Text('الفترة: $startDate إلى $endDate', style: pw.TextStyle(font: _font), textDirection: pw.TextDirection.rtl),
                pw.SizedBox(height: 20),
                
                ...orders.map((o) {
                  final items = itemsMap[o.id] ?? [];
                  return pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Container(
                        padding: const pw.EdgeInsets.all(5),
                        color: PdfColors.grey200,
                        child: pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Text('طلب #${o.orderNumber} | ${o.createdAt.substring(0, 10)}', style: pw.TextStyle(font: _fontBold)),
                            pw.Text('الحالة: ${o.statusAr}', style: pw.TextStyle(font: _font, fontSize: 9)),
                          ]
                        ),
                      ),
                      pw.Table(
                        border: pw.TableBorder.all(color: PdfColors.grey300),
                        children: [
                          pw.TableRow(
                            decoration: const pw.BoxDecoration(color: PdfColors.teal100),
                            children: [
                              _buildTableCell('القطعة', isHeader: true),
                              _buildTableCell('التعديل', isHeader: true),
                              _buildTableCell('العدد', isHeader: true),
                              _buildTableCell('السعر', isHeader: true),
                              _buildTableCell('الإجمالي', isHeader: true),
                            ],
                          ),
                          ...items.map((i) => pw.TableRow(
                            children: [
                              _buildTableCell(i.itemType),
                              _buildTableCell(i.alterationType),
                              _buildTableCell('${i.quantity}'),
                              _buildTableCell(_fmt.format(i.price)),
                              _buildTableCell(_fmt.format(i.price * i.quantity)),
                            ],
                          )),
                        ],
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.symmetric(vertical: 5, horizontal: 10),
                        child: pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.end,
                          children: [
                            pw.Text('الصافي: ${_fmt.format(o.netAmount)} ₪ | ', style: pw.TextStyle(font: _font, fontSize: 9)),
                            pw.Text('المدفوع: ${_fmt.format(o.paidAmount)} ₪ | ', style: pw.TextStyle(font: _font, fontSize: 9, color: PdfColors.green700)),
                            pw.Text('المتبقي: ${_fmt.format(o.remainingAmount)} ₪', style: pw.TextStyle(font: _fontBold, fontSize: 9, color: PdfColors.red700)),
                          ]
                        )
                      ),
                      pw.SizedBox(height: 15),
                    ]
                  );
                }),

                pw.Divider(color: PdfColors.grey500, thickness: 1),
                pw.SizedBox(height: 10),
                pw.Container(
                  padding: const pw.EdgeInsets.all(12),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.teal50, 
                    borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
                    border: pw.Border.all(color: PdfColors.teal)
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text('ملخص الحساب الكلي للفترة:', style: pw.TextStyle(font: _fontBold, fontSize: 14), textDirection: pw.TextDirection.rtl),
                      pw.SizedBox(height: 10),
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text('إجمالي الطلبات:', style: pw.TextStyle(font: _font), textDirection: pw.TextDirection.rtl),
                          pw.Text('${_fmt.format(totalNet)} ₪', style: pw.TextStyle(font: _fontBold), textDirection: pw.TextDirection.rtl),
                        ],
                      ),
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text('إجمالي المدفوع:', style: pw.TextStyle(font: _font), textDirection: pw.TextDirection.rtl),
                          pw.Text('${_fmt.format(totalPaid)} ₪', style: pw.TextStyle(font: _fontBold, color: PdfColors.green700), textDirection: pw.TextDirection.rtl),
                        ],
                      ),
                      pw.Divider(color: PdfColors.teal200),
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text('إجمالي المتبقي المستحق:', style: pw.TextStyle(font: _fontBold), textDirection: pw.TextDirection.rtl),
                          pw.Text('${_fmt.format(totalRemaining)} ₪', style: pw.TextStyle(font: _fontBold, fontSize: 16, color: PdfColors.red700), textDirection: pw.TextDirection.rtl),
                        ],
                      ),
                    ],
                  ),
                ),
              ]
            )
          ),
        ],
      ),
    );

    await Printing.layoutPdf(onLayout: (format) async => doc.save(), name: 'Shop_Statement_${customer.name}.pdf');
  }

  // 3. Generate Profit and Loss Report
  static Future<void> generatePLReport(int month, int year, double revenues, double expenses, List<Map<String,dynamic>> revDetails, List<Expense> expDetails) async {
    final doc = await _createDocument();
    
    final net = revenues - expenses;
    final isProfit = net >= 0;

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        textDirection: pw.TextDirection.rtl,
        header: (context) => _buildHeader(),
        footer: (context) => _buildFooter(),
        build: (context) => [
          pw.Directionality(
            textDirection: pw.TextDirection.rtl,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Center(child: pw.Text('تقرير الأرباح والخسائر (المطابقة الشهرية)', style: pw.TextStyle(font: _fontBold, fontSize: 20), textDirection: pw.TextDirection.rtl)),
                pw.Center(child: pw.Text('الشهر: $month / $year', style: pw.TextStyle(font: _font), textDirection: pw.TextDirection.rtl)),
                pw.SizedBox(height: 20),
                
                pw.Container(
                  padding: const pw.EdgeInsets.all(10),
                  decoration: pw.BoxDecoration(
                    color: isProfit ? PdfColors.green50 : PdfColors.red50,
                    border: pw.Border.all(color: isProfit ? PdfColors.green : PdfColors.red),
                    borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
                  ),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
                    children: [
                      pw.Column(
                        children: [
                          pw.Text('الإيرادات', style: pw.TextStyle(font: _font, color: PdfColors.grey700), textDirection: pw.TextDirection.rtl),
                          pw.Text('${_fmt.format(revenues)} ₪', style: pw.TextStyle(font: _fontBold, fontSize: 16), textDirection: pw.TextDirection.rtl),
                        ]
                      ),
                      pw.Column(
                        children: [
                          pw.Text('المصروفات', style: pw.TextStyle(font: _font, color: PdfColors.grey700), textDirection: pw.TextDirection.rtl),
                          pw.Text('${_fmt.format(expenses)} ₪', style: pw.TextStyle(font: _fontBold, fontSize: 16), textDirection: pw.TextDirection.rtl),
                        ]
                      ),
                      pw.Column(
                        children: [
                          pw.Text('الصافي', style: pw.TextStyle(font: _font, color: PdfColors.grey700), textDirection: pw.TextDirection.rtl),
                          pw.Text('${_fmt.format(net.abs())} ₪', style: pw.TextStyle(font: _fontBold, fontSize: 18, color: isProfit ? PdfColors.green700 : PdfColors.red700), textDirection: pw.TextDirection.rtl),
                          pw.Text(isProfit ? '(ربح)' : '(خسارة)', style: pw.TextStyle(font: _font, color: isProfit ? PdfColors.green700 : PdfColors.red700), textDirection: pw.TextDirection.rtl),
                        ]
                      ),
                    ],
                  ),
                ),
                
                pw.SizedBox(height: 20),
                pw.Text('تفاصيل الإيرادات', style: pw.TextStyle(font: _fontBold, fontSize: 16), textDirection: pw.TextDirection.rtl),
                pw.SizedBox(height: 5),
                pw.Table(
                  border: pw.TableBorder.all(color: PdfColors.grey300),
                  children: [
                    pw.TableRow(
                      decoration: const pw.BoxDecoration(color: PdfColors.blueGrey),
                      children: [
                        _buildTableCell('المصدر', isHeader: true),
                        _buildTableCell('التاريخ', isHeader: true),
                        _buildTableCell('طريقة الدفع', isHeader: true),
                        _buildTableCell('المبلغ', isHeader: true),
                      ],
                    ),
                    ...revDetails.map((r) => pw.TableRow(
                      children: [
                        _buildTableCell(r['source']),
                        _buildTableCell(r['date']),
                        _buildTableCell(r['method']),
                        _buildTableCell(_fmt.format(r['amount'])),
                      ],
                    )),
                  ],
                ),

                pw.SizedBox(height: 20),
                pw.Text('تفاصيل المصروفات', style: pw.TextStyle(font: _fontBold, fontSize: 16), textDirection: pw.TextDirection.rtl),
                pw.SizedBox(height: 5),
                pw.Table(
                  border: pw.TableBorder.all(color: PdfColors.grey300),
                  children: [
                    pw.TableRow(
                      decoration: const pw.BoxDecoration(color: PdfColors.blueGrey),
                      children: [
                        _buildTableCell('الفئة', isHeader: true),
                        _buildTableCell('المستلم', isHeader: true),
                        _buildTableCell('التاريخ', isHeader: true),
                        _buildTableCell('طريقة الدفع', isHeader: true),
                        _buildTableCell('المبلغ', isHeader: true),
                      ],
                    ),
                    ...expDetails.map((e) => pw.TableRow(
                      children: [
                        _buildTableCell(e.category),
                        _buildTableCell(e.recipient ?? '-'),
                        _buildTableCell(e.date.substring(0, 10)),
                        _buildTableCell(e.paymentMethod),
                        _buildTableCell(_fmt.format(e.amount)),
                      ],
                    )),
                  ],
                ),
              ]
            )
          ),
        ],
      ),
    );

    await Printing.layoutPdf(onLayout: (format) async => doc.save(), name: 'PL_${year}_$month.pdf');
  }

  // 4. Generate Expenses Report
  static Future<void> generateExpenseReport(String startDate, String endDate, List<Expense> expenses, double total, Map<String, double> byCategory, Map<String, double> byRecipient) async {
    final doc = await _createDocument();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        textDirection: pw.TextDirection.rtl,
        header: (context) => _buildHeader(),
        footer: (context) => _buildFooter(),
        build: (context) => [
          pw.Directionality(
            textDirection: pw.TextDirection.rtl,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Center(child: pw.Text('تقرير المصروفات', style: pw.TextStyle(font: _fontBold, fontSize: 20), textDirection: pw.TextDirection.rtl)),
                pw.Center(child: pw.Text('الفترة: $startDate إلى $endDate', style: pw.TextStyle(font: _font), textDirection: pw.TextDirection.rtl)),
                pw.SizedBox(height: 20),
                
                pw.Container(
                  padding: const pw.EdgeInsets.all(10),
                  decoration: pw.BoxDecoration(color: PdfColors.red50, borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8))),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.center,
                    children: [
                      pw.Text('الإجمالي: ${_fmt.format(total)} ₪', style: pw.TextStyle(font: _fontBold, fontSize: 18, color: PdfColors.red800), textDirection: pw.TextDirection.rtl),
                    ]
                  ),
                ),
                
                pw.SizedBox(height: 20),
                pw.Text('التفصيل حسب الفئة:', style: pw.TextStyle(font: _fontBold), textDirection: pw.TextDirection.rtl),
                pw.SizedBox(height: 5),
                ...byCategory.entries.map((e) => pw.Text('• ${e.key}: ${_fmt.format(e.value)} ₪', style: pw.TextStyle(font: _font), textDirection: pw.TextDirection.rtl)),
                
                pw.SizedBox(height: 15),
                pw.Text('التفصيل حسب المستلم:', style: pw.TextStyle(font: _fontBold), textDirection: pw.TextDirection.rtl),
                pw.SizedBox(height: 5),
                ...byRecipient.entries.map((e) => pw.Text('• ${e.key}: ${_fmt.format(e.value)} ₪', style: pw.TextStyle(font: _font), textDirection: pw.TextDirection.rtl)),
                
                pw.SizedBox(height: 20),
                pw.Text('سجل المصروفات:', style: pw.TextStyle(font: _fontBold, fontSize: 16), textDirection: pw.TextDirection.rtl),
                pw.SizedBox(height: 5),
                pw.Table(
                  border: pw.TableBorder.all(color: PdfColors.grey300),
                  children: [
                    pw.TableRow(
                      decoration: const pw.BoxDecoration(color: PdfColors.red300),
                      children: [
                        _buildTableCell('الفئة', isHeader: true),
                        _buildTableCell('المستلم', isHeader: true),
                        _buildTableCell('التاريخ', isHeader: true),
                        _buildTableCell('طريقة الدفع', isHeader: true),
                        _buildTableCell('المبلغ', isHeader: true),
                      ],
                    ),
                    ...expenses.map((e) => pw.TableRow(
                      children: [
                        _buildTableCell(e.category),
                        _buildTableCell(e.recipient ?? '-'),
                        _buildTableCell(e.date.substring(0, 10)),
                        _buildTableCell(e.paymentMethod),
                        _buildTableCell(_fmt.format(e.amount)),
                      ],
                    )),
                  ],
                ),
              ]
            )
          ),
        ],
      ),
    );

    await Printing.layoutPdf(onLayout: (format) async => doc.save(), name: 'Expenses.pdf');
  }

  // 5. Generate Orders Report
  static Future<void> generateOrdersReport(String startDate, String endDate, List<Order> orders, double totalNet, double totalPaid, double totalRemaining) async {
    final doc = await _createDocument();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        textDirection: pw.TextDirection.rtl,
        header: (context) => _buildHeader(),
        footer: (context) => _buildFooter(),
        build: (context) => [
          pw.Directionality(
            textDirection: pw.TextDirection.rtl,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Center(child: pw.Text('تقرير الطلبات', style: pw.TextStyle(font: _fontBold, fontSize: 20), textDirection: pw.TextDirection.rtl)),
                pw.Center(child: pw.Text('الفترة: $startDate إلى $endDate', style: pw.TextStyle(font: _font), textDirection: pw.TextDirection.rtl)),
                pw.SizedBox(height: 20),
                
                pw.Container(
                  padding: const pw.EdgeInsets.all(10),
                  decoration: pw.BoxDecoration(color: PdfColors.teal50, borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8))),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
                    children: [
                      pw.Column(children: [pw.Text('الصافي', style: pw.TextStyle(font: _font), textDirection: pw.TextDirection.rtl), pw.Text(_fmt.format(totalNet), style: pw.TextStyle(font: _fontBold), textDirection: pw.TextDirection.rtl)]),
                      pw.Column(children: [pw.Text('المدفوع', style: pw.TextStyle(font: _font), textDirection: pw.TextDirection.rtl), pw.Text(_fmt.format(totalPaid), style: pw.TextStyle(font: _fontBold, color: PdfColors.green), textDirection: pw.TextDirection.rtl)]),
                      pw.Column(children: [pw.Text('المتبقي', style: pw.TextStyle(font: _font), textDirection: pw.TextDirection.rtl), pw.Text(_fmt.format(totalRemaining), style: pw.TextStyle(font: _fontBold, color: PdfColors.red), textDirection: pw.TextDirection.rtl)]),
                    ]
                  ),
                ),
                
                pw.SizedBox(height: 20),
                pw.Table(
                  border: pw.TableBorder.all(color: PdfColors.grey300),
                  children: [
                    pw.TableRow(
                      decoration: const pw.BoxDecoration(color: PdfColors.teal700),
                      children: [
                        _buildTableCell('رقم الطلب', isHeader: true),
                        _buildTableCell('الزبون', isHeader: true),
                        _buildTableCell('التاريخ', isHeader: true),
                        _buildTableCell('الحالة', isHeader: true),
                        _buildTableCell('الصافي', isHeader: true),
                        _buildTableCell('المتبقي', isHeader: true),
                      ],
                    ),
                    ...orders.map((o) => pw.TableRow(
                      children: [
                        _buildTableCell(o.orderNumber),
                        _buildTableCell(o.customerName ?? '-'),
                        _buildTableCell(o.createdAt.substring(0, 10)),
                        _buildTableCell(o.statusAr),
                        _buildTableCell(_fmt.format(o.netAmount)),
                        _buildTableCell(_fmt.format(o.remainingAmount)),
                      ],
                    )),
                  ],
                ),
              ]
            )
          ),
        ],
      ),
    );

    await Printing.layoutPdf(onLayout: (format) async => doc.save(), name: 'Orders_Report.pdf');
  }

  // 6. Generate Revenue Report
  static Future<void> generateRevenueReport(String startDate, String endDate, List<Map<String, dynamic>> details, double total) async {
    final doc = await _createDocument();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        textDirection: pw.TextDirection.rtl,
        header: (context) => _buildHeader(),
        footer: (context) => _buildFooter(),
        build: (context) => [
          pw.Directionality(
            textDirection: pw.TextDirection.rtl,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Center(child: pw.Text('تقرير الإيرادات (المقبوضات)', style: pw.TextStyle(font: _fontBold, fontSize: 20), textDirection: pw.TextDirection.rtl)),
                pw.Center(child: pw.Text('الفترة: $startDate إلى $endDate', style: pw.TextStyle(font: _font), textDirection: pw.TextDirection.rtl)),
                pw.SizedBox(height: 20),
                
                pw.Container(
                  padding: const pw.EdgeInsets.all(10),
                  decoration: pw.BoxDecoration(color: PdfColors.green50, borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8))),
                  child: pw.Center(child: pw.Text('إجمالي المقبوضات: ${_fmt.format(total)} ₪', style: pw.TextStyle(font: _fontBold, fontSize: 18, color: PdfColors.green800), textDirection: pw.TextDirection.rtl)),
                ),
                
                pw.SizedBox(height: 20),
                pw.Table(
                  border: pw.TableBorder.all(color: PdfColors.grey300),
                  children: [
                    pw.TableRow(
                      decoration: const pw.BoxDecoration(color: PdfColors.green700),
                      children: [
                        _buildTableCell('المصدر', isHeader: true),
                        _buildTableCell('التاريخ', isHeader: true),
                        _buildTableCell('طريقة الدفع', isHeader: true),
                        _buildTableCell('المبلغ', isHeader: true),
                      ],
                    ),
                    ...details.map((r) => pw.TableRow(
                      children: [
                        _buildTableCell(r['source']),
                        _buildTableCell(r['date']),
                        _buildTableCell(r['method']),
                        _buildTableCell(_fmt.format(r['amount'])),
                      ],
                    )),
                  ],
                ),
              ]
            )
          ),
        ],
      ),
    );

    await Printing.layoutPdf(onLayout: (format) async => doc.save(), name: 'Revenue_Report.pdf');
  }

  // 7. Generate Debts Report
  static Future<void> generateDebtsReport(List<Map<String, dynamic>> debtors, double total) async {
    final doc = await _createDocument();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        textDirection: pw.TextDirection.rtl,
        header: (context) => _buildHeader(),
        footer: (context) => _buildFooter(),
        build: (context) => [
          pw.Directionality(
            textDirection: pw.TextDirection.rtl,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Center(child: pw.Text('تقرير الديون المتبقية', style: pw.TextStyle(font: _fontBold, fontSize: 20), textDirection: pw.TextDirection.rtl)),
                pw.Center(child: pw.Text('تاريخ التقرير: ${DateTime.now().toString().substring(0, 16)}', style: pw.TextStyle(font: _font), textDirection: pw.TextDirection.rtl)),
                pw.SizedBox(height: 20),
                
                pw.Container(
                  padding: const pw.EdgeInsets.all(10),
                  decoration: pw.BoxDecoration(color: PdfColors.orange50, borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8))),
                  child: pw.Center(child: pw.Text('إجمالي الديون: ${_fmt.format(total)} ₪', style: pw.TextStyle(font: _fontBold, fontSize: 18, color: PdfColors.orange800), textDirection: pw.TextDirection.rtl)),
                ),
                
                pw.SizedBox(height: 20),
                pw.Table(
                  border: pw.TableBorder.all(color: PdfColors.grey300),
                  children: [
                    pw.TableRow(
                      decoration: const pw.BoxDecoration(color: PdfColors.orange700),
                      children: [
                        _buildTableCell('الاسم', isHeader: true),
                        _buildTableCell('الهاتف', isHeader: true),
                        _buildTableCell('النوع', isHeader: true),
                        _buildTableCell('عدد الطلبات', isHeader: true),
                        _buildTableCell('المبلغ المتبقي', isHeader: true),
                      ],
                    ),
                    ...debtors.map((d) => pw.TableRow(
                      children: [
                        _buildTableCell(d['name']),
                        _buildTableCell(d['phone']),
                        _buildTableCell(d['type'] == 'shop' ? 'محل' : 'فرد'),
                        _buildTableCell('${d['ordersCount']}'),
                        _buildTableCell(_fmt.format(d['debt'])),
                      ],
                    )),
                  ],
                ),
              ]
            )
          ),
        ],
      ),
    );

    await Printing.layoutPdf(onLayout: (format) async => doc.save(), name: 'Debts_Report.pdf');
  }

  // 8. Generate Customers Report
  static Future<void> generateCustomersReport(List<Map<String, dynamic>> stats) async {
    final doc = await _createDocument();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        textDirection: pw.TextDirection.rtl,
        header: (context) => _buildHeader(),
        footer: (context) => _buildFooter(),
        build: (context) => [
          pw.Directionality(
            textDirection: pw.TextDirection.rtl,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Center(child: pw.Text('تقرير العملاء وإحصائيات التعامل', style: pw.TextStyle(font: _fontBold, fontSize: 20), textDirection: pw.TextDirection.rtl)),
                pw.SizedBox(height: 20),
                
                pw.Table(
                  border: pw.TableBorder.all(color: PdfColors.grey300),
                  children: [
                    pw.TableRow(
                      decoration: const pw.BoxDecoration(color: PdfColors.blueGrey700),
                      children: [
                        _buildTableCell('الاسم', isHeader: true),
                        _buildTableCell('الهاتف', isHeader: true),
                        _buildTableCell('النوع', isHeader: true),
                        _buildTableCell('الطلبات', isHeader: true),
                        _buildTableCell('إجمالي التعامل', isHeader: true),
                        _buildTableCell('الديون', isHeader: true),
                      ],
                    ),
                    ...stats.map((s) => pw.TableRow(
                      children: [
                        _buildTableCell(s['customer'].displayName),
                        _buildTableCell(s['customer'].phone),
                        _buildTableCell(s['customer'].typeAr),
                        _buildTableCell('${s['ordersCount']}'),
                        _buildTableCell(_fmt.format(s['totalSpent'])),
                        _buildTableCell(_fmt.format(s['debt'])),
                      ],
                    )),
                  ],
                ),
              ]
            )
          ),
        ],
      ),
    );

    await Printing.layoutPdf(onLayout: (format) async => doc.save(), name: 'Customers_Report.pdf');
  }

  // 9. Generate Payment Method Statement Report
  static Future<void> generatePaymentMethodStatementReport(
    String method,
    String startDate,
    String endDate,
    double totalIncome,
    double totalExpense,
    double net,
    List<Map<String, dynamic>> items,
  ) async {
    final doc = await _createDocument();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        textDirection: pw.TextDirection.rtl,
        header: (context) => _buildHeader(),
        footer: (context) => _buildFooter(),
        build: (context) => [
          pw.Directionality(
            textDirection: pw.TextDirection.rtl,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Center(child: pw.Text('كشف حساب طريقة الدفع ($method)', style: pw.TextStyle(font: _fontBold, fontSize: 20), textDirection: pw.TextDirection.rtl)),
                pw.Center(child: pw.Text('الفترة: $startDate إلى $endDate', style: pw.TextStyle(font: _font), textDirection: pw.TextDirection.rtl)),
                pw.SizedBox(height: 20),
                
                pw.Container(
                  padding: const pw.EdgeInsets.all(10),
                  decoration: pw.BoxDecoration(
                    color: net >= 0 ? PdfColors.green50 : PdfColors.red50,
                    borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
                    border: pw.Border.all(color: net >= 0 ? PdfColors.green : PdfColors.red),
                  ),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
                    children: [
                      pw.Column(children: [
                        pw.Text('إجمالي الدخل', style: pw.TextStyle(font: _font), textDirection: pw.TextDirection.rtl),
                        pw.Text('${_fmt.format(totalIncome)} ₪', style: pw.TextStyle(font: _fontBold, color: PdfColors.green800), textDirection: pw.TextDirection.rtl),
                      ]),
                      pw.Column(children: [
                        pw.Text('إجمالي المصروفات', style: pw.TextStyle(font: _font), textDirection: pw.TextDirection.rtl),
                        pw.Text('${_fmt.format(totalExpense)} ₪', style: pw.TextStyle(font: _fontBold, color: PdfColors.red800), textDirection: pw.TextDirection.rtl),
                      ]),
                      pw.Column(children: [
                        pw.Text('الصافي', style: pw.TextStyle(font: _font), textDirection: pw.TextDirection.rtl),
                        pw.Text('${_fmt.format(net)} ₪', style: pw.TextStyle(font: _fontBold, fontSize: 16, color: net >= 0 ? PdfColors.green800 : PdfColors.red800), textDirection: pw.TextDirection.rtl),
                      ]),
                    ],
                  ),
                ),
                
                pw.SizedBox(height: 20),
                pw.Table(
                  border: pw.TableBorder.all(color: PdfColors.grey300),
                  children: [
                    pw.TableRow(
                      decoration: const pw.BoxDecoration(color: PdfColors.teal700),
                      children: [
                        _buildTableCell('التاريخ', isHeader: true),
                        _buildTableCell('النوع', isHeader: true),
                        _buildTableCell('التفاصيل / البيان', isHeader: true),
                        _buildTableCell('المبلغ', isHeader: true),
                      ],
                    ),
                    ...items.map((item) => pw.TableRow(
                      children: [
                        _buildTableCell(item['date'].toString().substring(0, 10)),
                        _buildTableCell(item['type'] == 'income' ? 'إيراد' : 'مصروف'),
                        _buildTableCell(item['title'].toString()),
                        _buildTableCell('${item['type'] == 'income' ? '+' : '-'}${_fmt.format(item['amount'])} ₪'),
                      ],
                    )),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );

    await Printing.layoutPdf(onLayout: (format) async => doc.save(), name: 'Statement_$method.pdf');
  }
}


