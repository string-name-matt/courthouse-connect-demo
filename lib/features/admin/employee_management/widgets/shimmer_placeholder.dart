import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

class ShimmerPlaceholder extends StatelessWidget {
  const ShimmerPlaceholder({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Shimmer.fromColors(
            baseColor: Colors.grey.shade300,
            highlightColor: Colors.grey.shade100,
            child: Container(
              width: 200,
              height: 30,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              for (int i = 0; i < 2; i++) ...[
                Shimmer.fromColors(
                  baseColor: Colors.grey.shade300,
                  highlightColor: Colors.grey.shade100,
                  child: Container(
                    margin: const EdgeInsets.only(right: 16),
                    width: 150,
                    height: 50,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ]
            ],
          ),
          const SizedBox(height: 20),
          Expanded(
            child: SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                    minWidth: MediaQuery.of(context).size.width),
                child: DataTable(
                  columnSpacing: 12.0,
                  horizontalMargin: 8.0,
                  headingRowColor: MaterialStateColor.resolveWith(
                          (states) => Colors.blueGrey.shade100),
                  border: TableBorder.all(color: Colors.grey.shade200),
                  columns: List.generate(
                    4,
                        (index) => DataColumn(
                      label: _shimmerCell(),
                    ),
                  ),
                  rows: List.generate(
                    10,
                        (index) => DataRow(
                      color: MaterialStateProperty.resolveWith<Color>(
                            (states) => index.isEven
                            ? Colors.grey.shade50
                            : Colors.white,
                      ),
                      cells: List.generate(
                        4,
                            (index) => DataCell(_shimmerCell()),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _shimmerCell({double width = 100, double height = 20}) {
    return Shimmer.fromColors(
      baseColor: Colors.grey.shade300,
      highlightColor: Colors.grey.shade100,
      child: Container(
        width: width,
        height: height,
        color: Colors.white,
      ),
    );
  }
}
