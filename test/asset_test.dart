import 'package:flutter_test/flutter_test.dart';
import 'package:rspn/models/asset.dart';

Asset _base({bool depreciationEnabled = false}) {
  return Asset(
    id: 'a1',
    category: 'Computer Equipment',
    typeOfItem: 'Laptop',
    itemName: 'Test Laptop',
    inventoryCode: 'RSPN/001',
    serialNo: 'SN1',
    project: 'PINS ER-2',
    custody: 'IT Store',
    location: 'IT Store',
    purchaseValue: 120000,
    farValue: 120000,
    flaggedForInsurance: false,
    verified: false,
    status: 'active',
    createdAt: DateTime(2023, 1, 1),
    updatedAt: DateTime(2023, 1, 1),
    depreciationEnabled: depreciationEnabled,
    depreciationStartDate: DateTime(2023, 1, 1),
    usefulLifeYears: 4,
    salvageValue: 20000,
  );
}

void main() {
  group('Depreciation (straight-line)', () {
    test('disabled depreciation returns purchase value', () {
      final a = _base();
      expect(a.depreciatedValue(), a.purchaseValue);
      expect(a.annualDepreciation, 0);
    });

    test('annual depreciation is (cost - salvage) / life', () {
      final a = _base(depreciationEnabled: true);
      expect(a.annualDepreciation, 25000); // (120000 - 20000) / 4
    });

    test('value at start date equals purchase value', () {
      final a = _base(depreciationEnabled: true);
      expect(a.depreciatedValue(asOf: DateTime(2023, 1, 1)), 120000);
    });

    test('value after one year equals purchase - one year of depreciation', () {
      final a = _base(depreciationEnabled: true);
      final value = a.depreciatedValue(asOf: DateTime(2024, 1, 1));
      expect(value, closeTo(95000, 0.01)); // 120000 - 25000
    });

    test('value never drops below salvage value', () {
      final a = _base(depreciationEnabled: true);
      final value = a.depreciatedValue(asOf: DateTime(2035, 1, 1));
      expect(value, a.salvageValue);
    });

    test('zero useful life falls back to purchase value (no crash)', () {
      final a = Asset(
        id: 'a2',
        category: 'Other',
        typeOfItem: '',
        itemName: 'X',
        inventoryCode: 'RSPN/002',
        serialNo: '',
        project: '',
        custody: '',
        location: '',
        purchaseValue: 5000,
        farValue: 0,
        flaggedForInsurance: false,
        verified: false,
        status: 'active',
        createdAt: DateTime(2024),
        updatedAt: DateTime(2024),
        depreciationEnabled: true,
        depreciationStartDate: DateTime(2024),
        usefulLifeYears: 0,
        salvageValue: 0,
      );
      expect(a.depreciatedValue(), 5000);
    });
  });

  group('copyWith', () {
    test('preserves depreciation fields when not overridden', () {
      final a = _base(depreciationEnabled: true);
      final b = a.copyWith(itemName: 'Renamed');
      expect(b.itemName, 'Renamed');
      expect(b.depreciationEnabled, true);
      expect(b.usefulLifeYears, 4);
    });

    test('can clear depreciation when explicitly set to false', () {
      final a = _base(depreciationEnabled: true);
      final b = a.copyWith(depreciationEnabled: false);
      expect(b.depreciationEnabled, false);
    });
  });
}
