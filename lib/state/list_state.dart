import '../models/page_result.dart';

/// Запечатанный класс состояний загрузки списка (Приложение В, уровень «5»).
sealed class ListState<T> {
  const ListState();
}

class ListLoading<T> extends ListState<T> {
  const ListLoading();
}

class ListLoaded<T> extends ListState<T> {
  final PageResult<T> result;
  const ListLoaded(this.result);
}

class ListFailed<T> extends ListState<T> {
  final String message;
  const ListFailed(this.message);
}
