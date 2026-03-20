class BillOfMaterial {
  final String materialCode;
  final String materialName;
  final String quantity;
  final String totalRequired;
  final String unit;

  BillOfMaterial({
    required this.materialCode,
    required this.materialName,
    required this.quantity,
    required this.totalRequired,
    required this.unit,
  });

  factory BillOfMaterial.fromJson(Map<String, dynamic> json) {
    return BillOfMaterial(
      materialCode: json['material_code'] as String,
      materialName: json['material_name'] as String,
      quantity: json['quantity'] as String,
      totalRequired: json['total_required'] as String,
      unit: json['unit'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'material_code': materialCode,
      'material_name': materialName,
      'quantity': quantity,
      'total_required': totalRequired,
      'unit': unit,
    };
  }
}

class AssignedStage {
  final int batchId;
  final int batchStageId;
  final String batchStatus;
  final String completedQty;
  final String expectedCompletionDate;
  final int floor;
  final int? orderId;
  final String plannedQty;
  final String productName;
  final String productionCode;
  final String stageName;
  final String stageStatus;
  final List<BillOfMaterial> billOfMaterials;

  AssignedStage({
    required this.batchId,
    required this.batchStageId,
    required this.batchStatus,
    required this.completedQty,
    required this.expectedCompletionDate,
    required this.floor,
    this.orderId,
    required this.plannedQty,
    required this.productName,
    required this.productionCode,
    required this.stageName,
    required this.stageStatus,
    required this.billOfMaterials,
  });

  factory AssignedStage.fromJson(Map<String, dynamic> json) {
    return AssignedStage(
      batchId: json['batch_id'] as int,
      batchStageId: json['batch_stage_id'] as int,
      batchStatus: json['batch_status'] as String,
      completedQty: json['completed_qty'] as String,
      expectedCompletionDate: json['expected_completion_date'] as String,
      floor: json['floor'] as int,
      orderId: json['order_id'] as int?,
      plannedQty: json['planned_qty'] as String,
      productName: json['product_name'] as String,
      productionCode: json['production_code'] as String,
      stageName: json['stage_name'] as String,
      stageStatus: json['stage_status'] as String,
      billOfMaterials: (json['bill_of_materials'] as List<dynamic>?)
              ?.map((item) => BillOfMaterial.fromJson(item as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'batch_id': batchId,
      'batch_stage_id': batchStageId,
      'batch_status': batchStatus,
      'completed_qty': completedQty,
      'expected_completion_date': expectedCompletionDate,
      'floor': floor,
      'order_id': orderId,
      'planned_qty': plannedQty,
      'product_name': productName,
      'production_code': productionCode,
      'stage_name': stageName,
      'stage_status': stageStatus,
      'bill_of_materials': billOfMaterials.map((item) => item.toJson()).toList(),
    };
  }
}
