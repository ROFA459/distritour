from django.shortcuts import render
from rest_framework import permissions, status
from rest_framework.generics import ListAPIView, RetrieveAPIView
from rest_framework.response import Response
from rest_framework.views import APIView

from .models import Produit
from .serializers import LoginSerializer, ProduitSerializer, RegisterSerializer


class LoginView(APIView):
    permission_classes = (permissions.AllowAny,)

    def post(self, request):
        serializer = LoginSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        return Response(serializer.validated_data)


class RegisterView(APIView):
    permission_classes = (permissions.AllowAny,)

    def post(self, request):
        serializer = RegisterSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        user = serializer.save()
        return Response(
            RegisterSerializer(user).data,
            status=status.HTTP_201_CREATED,
        )


class ProduitListView(ListAPIView):
    queryset = Produit.objects.filter(disponible=True)
    serializer_class = ProduitSerializer


class ProduitDetailView(RetrieveAPIView):
    queryset = Produit.objects.all()
    serializer_class = ProduitSerializer