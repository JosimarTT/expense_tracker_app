import 'package:expense_tracker_app/core/errors/user_error.dart';
import 'package:flutter_test/flutter_test.dart';

/// Matches an error the user is told about for [problem].
Matcher isProblem(Problem problem) =>
    isA<ProblemError>().having((error) => error.problem, 'problem', problem);

Matcher throwsProblem(Problem problem) => throwsA(isProblem(problem));
