import 'package:agenda_online/core/http/api_client.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('maps server errors to a safe message', () {
    final dio = Dio();
    final request = RequestOptions(
      path: '/api/v2/diaries/private-id',
      headers: {'Authorization': 'Bearer private-token'},
      data: {'payload': 'private-child-data'},
    );
    final error = DioException(
      requestOptions: request,
      response: Response<dynamic>(
        requestOptions: request,
        statusCode: 422,
        data: {'message': 'Nome e telefone privados'},
      ),
      message: 'Bearer private-token',
    );

    final mapped = ApiClient(
      dio: dio,
    ).mapDioError(error, fallback: 'Não foi possível concluir a operação.');

    expect(mapped.message, 'Não foi possível concluir a operação.');
    expect(mapped.toString(), isNot(contains('Nome e telefone privados')));
    expect(mapped.toString(), isNot(contains('private-token')));
    expect(mapped.toString(), isNot(contains('private-child-data')));
  });
}
