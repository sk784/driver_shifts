// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'auth_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AuthState {





@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AuthState);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'AuthState()';
}


}

/// @nodoc
class $AuthStateCopyWith<$Res>  {
$AuthStateCopyWith(AuthState _, $Res Function(AuthState) __);
}


/// Adds pattern-matching-related methods to [AuthState].
extension AuthStatePatterns on AuthState {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( AuthRestoring value)?  restoring,TResult Function( AuthSignedOut value)?  signedOut,TResult Function( AuthSignedIn value)?  signedIn,required TResult orElse(),}){
final _that = this;
switch (_that) {
case AuthRestoring() when restoring != null:
return restoring(_that);case AuthSignedOut() when signedOut != null:
return signedOut(_that);case AuthSignedIn() when signedIn != null:
return signedIn(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( AuthRestoring value)  restoring,required TResult Function( AuthSignedOut value)  signedOut,required TResult Function( AuthSignedIn value)  signedIn,}){
final _that = this;
switch (_that) {
case AuthRestoring():
return restoring(_that);case AuthSignedOut():
return signedOut(_that);case AuthSignedIn():
return signedIn(_that);}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( AuthRestoring value)?  restoring,TResult? Function( AuthSignedOut value)?  signedOut,TResult? Function( AuthSignedIn value)?  signedIn,}){
final _that = this;
switch (_that) {
case AuthRestoring() when restoring != null:
return restoring(_that);case AuthSignedOut() when signedOut != null:
return signedOut(_that);case AuthSignedIn() when signedIn != null:
return signedIn(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function()?  restoring,TResult Function( bool busy,  String? error)?  signedOut,TResult Function( String login)?  signedIn,required TResult orElse(),}) {final _that = this;
switch (_that) {
case AuthRestoring() when restoring != null:
return restoring();case AuthSignedOut() when signedOut != null:
return signedOut(_that.busy,_that.error);case AuthSignedIn() when signedIn != null:
return signedIn(_that.login);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function()  restoring,required TResult Function( bool busy,  String? error)  signedOut,required TResult Function( String login)  signedIn,}) {final _that = this;
switch (_that) {
case AuthRestoring():
return restoring();case AuthSignedOut():
return signedOut(_that.busy,_that.error);case AuthSignedIn():
return signedIn(_that.login);}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function()?  restoring,TResult? Function( bool busy,  String? error)?  signedOut,TResult? Function( String login)?  signedIn,}) {final _that = this;
switch (_that) {
case AuthRestoring() when restoring != null:
return restoring();case AuthSignedOut() when signedOut != null:
return signedOut(_that.busy,_that.error);case AuthSignedIn() when signedIn != null:
return signedIn(_that.login);case _:
  return null;

}
}

}

/// @nodoc


class AuthRestoring implements AuthState {
  const AuthRestoring();







@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AuthRestoring);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'AuthState.restoring()';
}


}




/// @nodoc


class AuthSignedOut implements AuthState {
  const AuthSignedOut({this.busy = false, this.error});


@JsonKey() final  bool busy;
 final  String? error;

/// Create a copy of AuthState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AuthSignedOutCopyWith<AuthSignedOut> get copyWith => _$AuthSignedOutCopyWithImpl<AuthSignedOut>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AuthSignedOut&&(identical(other.busy, busy) || other.busy == busy)&&(identical(other.error, error) || other.error == error));
}


@override
int get hashCode => Object.hash(runtimeType,busy,error);

@override
String toString() {
  return 'AuthState.signedOut(busy: $busy, error: $error)';
}


}

/// @nodoc
abstract mixin class $AuthSignedOutCopyWith<$Res> implements $AuthStateCopyWith<$Res> {
  factory $AuthSignedOutCopyWith(AuthSignedOut value, $Res Function(AuthSignedOut) _then) = _$AuthSignedOutCopyWithImpl;
@useResult
$Res call({
 bool busy, String? error
});




}
/// @nodoc
class _$AuthSignedOutCopyWithImpl<$Res>
    implements $AuthSignedOutCopyWith<$Res> {
  _$AuthSignedOutCopyWithImpl(this._self, this._then);

  final AuthSignedOut _self;
  final $Res Function(AuthSignedOut) _then;

/// Create a copy of AuthState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? busy = null,Object? error = freezed,}) {
  return _then(AuthSignedOut(
busy: null == busy ? _self.busy : busy // ignore: cast_nullable_to_non_nullable
as bool,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc


class AuthSignedIn implements AuthState {
  const AuthSignedIn(this.login);


 final  String login;

/// Create a copy of AuthState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AuthSignedInCopyWith<AuthSignedIn> get copyWith => _$AuthSignedInCopyWithImpl<AuthSignedIn>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AuthSignedIn&&(identical(other.login, login) || other.login == login));
}


@override
int get hashCode => Object.hash(runtimeType,login);

@override
String toString() {
  return 'AuthState.signedIn(login: $login)';
}


}

/// @nodoc
abstract mixin class $AuthSignedInCopyWith<$Res> implements $AuthStateCopyWith<$Res> {
  factory $AuthSignedInCopyWith(AuthSignedIn value, $Res Function(AuthSignedIn) _then) = _$AuthSignedInCopyWithImpl;
@useResult
$Res call({
 String login
});




}
/// @nodoc
class _$AuthSignedInCopyWithImpl<$Res>
    implements $AuthSignedInCopyWith<$Res> {
  _$AuthSignedInCopyWithImpl(this._self, this._then);

  final AuthSignedIn _self;
  final $Res Function(AuthSignedIn) _then;

/// Create a copy of AuthState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? login = null,}) {
  return _then(AuthSignedIn(
null == login ? _self.login : login // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
