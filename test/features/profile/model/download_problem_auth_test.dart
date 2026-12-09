import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/profile/model/download_problem.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';

void main() {
  test('a 401 with a Basic challenge asks for credentials, without one the link is refused', () {
    expect(DownloadProblem.ofStatus(401, wwwAuthenticate: ['Basic realm="sub"']), DownloadProblem.authRequired);
    expect(DownloadProblem.ofStatus(401), DownloadProblem.denied);
    expect(DownloadProblem.ofStatus(403, wwwAuthenticate: ['Basic realm="sub"']), DownloadProblem.denied);
    expect(DownloadProblem.authRequired.mayPass, isFalse);
  });

  test('the core download tells the challenge by its header', () {
    final response = FetchUrlResponse(
      statusCode: 401,
      headers: [HttpHeader(name: 'www-authenticate', value: 'Basic realm="sub"')],
    );
    expect(DownloadProblem.ofCore(response), DownloadProblem.authRequired);
  });
}
