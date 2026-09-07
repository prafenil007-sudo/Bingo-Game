Map<String, dynamic> toMap(
  Object? value,
) {
  if (value is Map) {
    final result =
        <String, dynamic>{};

    value.forEach((key, value) {
      result[key.toString()] =
          value;
    });

    return result;
  }

  return {};
}

List<int> readBoard(
  Object? value,
) {
  if (value is List) {
    return value
        .where(
          (item) => item != null,
        )
        .map(
          (item) =>
              (item as num).toInt(),
        )
        .toList();
  }

  if (value is Map) {
    final entries =
        value.entries.toList();

    entries.sort((a, b) {
      final first = int.tryParse(
            a.key.toString(),
          ) ??
          0;

      final second = int.tryParse(
            b.key.toString(),
          ) ??
          0;

      return first.compareTo(
        second,
      );
    });

    return entries
        .map(
          (entry) =>
              (entry.value as num)
                  .toInt(),
        )
        .toList();
  }

  return [];
}

Set<int> readCalledNumbers(
  Object? value,
) {
  final numbers = <int>{};

  if (value is Map) {
    for (final entry
        in value.entries) {
      if (entry.value == true) {
        String key =
            entry.key.toString();

        if (key.startsWith('n')) {
          key = key.substring(1);
        }

        final number =
            int.tryParse(key);

        if (number != null) {
          numbers.add(number);
        }
      }
    }
  }

  return numbers;
}

int calculateCompletedLines({
  required List<int> board,
  required Set<int> calledNumbers,
  required int size,
}) {
  if (board.length !=
      size * size) {
    return 0;
  }

  int lines = 0;

  // ROWS
  for (int row = 0;
      row < size;
      row++) {
    bool complete = true;

    for (int col = 0;
        col < size;
        col++) {
      final index =
          row * size + col;

      if (!calledNumbers.contains(
        board[index],
      )) {
        complete = false;
        break;
      }
    }

    if (complete) {
      lines++;
    }
  }

  // COLUMNS
  for (int col = 0;
      col < size;
      col++) {
    bool complete = true;

    for (int row = 0;
        row < size;
        row++) {
      final index =
          row * size + col;

      if (!calledNumbers.contains(
        board[index],
      )) {
        complete = false;
        break;
      }
    }

    if (complete) {
      lines++;
    }
  }

  // DIAGONAL 1
  bool diagonal1 = true;

  for (int i = 0;
      i < size;
      i++) {
    final index =
        i * size + i;

    if (!calledNumbers.contains(
      board[index],
    )) {
      diagonal1 = false;
      break;
    }
  }

  if (diagonal1) {
    lines++;
  }

  // DIAGONAL 2
  bool diagonal2 = true;

  for (int i = 0;
      i < size;
      i++) {
    final index =
        i * size +
            (size - 1 - i);

    if (!calledNumbers.contains(
      board[index],
    )) {
      diagonal2 = false;
      break;
    }
  }

  if (diagonal2) {
    lines++;
  }

  return lines;
}