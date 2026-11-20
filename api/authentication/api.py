from django.contrib.auth import authenticate
from django.db import transaction
from rest_framework import serializers
from rest_framework.authtoken.models import Token
from rest_framework.decorators import (
    api_view,
    authentication_classes,
    permission_classes,
)
from rest_framework.exceptions import AuthenticationFailed, NotAuthenticated
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import exception_handler as drf_exception_handler

from .models import User
from .views import _revoke_sessions


def exception_handler(exc, context):
    """Kontrak 401 lama (error_code/message) berlaku untuk semua API."""
    response = drf_exception_handler(exc, context)
    if isinstance(exc, (NotAuthenticated, AuthenticationFailed)):
        response.data = {'error_code': 'login_required', 'message': 'Silakan masuk terlebih dahulu.'}
    return response


class LoginSerializer(serializers.Serializer):
    username = serializers.CharField()
    password = serializers.CharField(write_only=True)

    def validate(self, attrs):
        user = authenticate(self.context['request'], **attrs)
        # Aturan sama dengan LoginForm: akun tanpa peran tidak boleh masuk.
        if user is None or not (user.is_superuser or user.roles.exists()):
            raise serializers.ValidationError('Username atau password tidak valid.')
        return {'user': user}


@api_view(['POST'])
@authentication_classes([])
@permission_classes([AllowAny])
def api_login(request):
    serializer = LoginSerializer(data=request.data, context={'request': request})
    serializer.is_valid(raise_exception=True)
    user = serializer.validated_data['user']
    with transaction.atomic():
        User.objects.select_for_update().get(pk=user.pk)
        _revoke_sessions(user)  # satu login aktif per akun, sama seperti login web
        token = Token.objects.create(user=user)
    return Response({'token': token.key})


@api_view(['POST'])
@permission_classes([IsAuthenticated])
def api_logout(request):
    with transaction.atomic():
        User.objects.select_for_update().get(pk=request.user.pk)
        _revoke_sessions(request.user)
    return Response(status=204)
