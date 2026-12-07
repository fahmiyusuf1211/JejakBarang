<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Validator;

class AuthController extends Controller
{
    /**
     * Registrasi pengguna baru
     */
    public function register(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'nama' => 'required|string|max:100',
            'email' => 'required|email|max:100|unique:pengguna,email',
            'username' => 'required|string|max:50|unique:pengguna,username',
            'nomor_telepon' => 'required|string|max:15',
            'password' => 'required|string|min:6',
            'role' => 'nullable|string|in:Pemilik,Penemu',
        ], [
            'nama.required' => 'Nama lengkap wajib diisi',
            'email.required' => 'Alamat email wajib diisi',
            'email.unique' => 'Email ini sudah terdaftar',
            'username.required' => 'Username wajib diisi',
            'username.unique' => 'Username sudah digunakan',
            'nomor_telepon.required' => 'Nomor telepon wajib diisi',
            'password.required' => 'Kata sandi wajib diisi',
            'password.min' => 'Kata sandi minimal 6 karakter',
            'role.in' => 'Role akun harus Pemilik atau Penemu',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'message' => 'Validasi gagal',
                'errors' => $validator->errors(),
            ], 422);
        }

        $user = User::create([
            'nama' => $request->nama,
            'email' => $request->email,
            'username' => $request->username,
            'nomor_telepon' => $request->nomor_telepon,
            'password' => Hash::make($request->password),
            'role' => $request->role ?? 'Pemilik',
        ]);

        $token = $user->createToken('lost_and_found_token')->plainTextToken;

        return response()->json([
            'success' => true,
            'message' => 'Registrasi pengguna berhasil',
            'data' => [
                'user' => [
                    'id_pengguna' => $user->id_pengguna,
                    'nama' => $user->nama,
                    'email' => $user->email,
                    'nomor_telepon' => $user->nomor_telepon,
                    'username' => $user->username,
                    'role' => $user->role,
                ],
                'token' => $token,
                'token_type' => 'Bearer',
            ],
        ], 201);
    }

    /**
     * Login pengguna & penerbitan token Sanctum
     */
    public function login(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'identifier' => 'required_without:username|string',
            'username' => 'required_without:identifier|string',
            'password' => 'required|string',
        ], [
            'identifier.required_without' => 'Username atau email wajib diisi',
            'username.required_without' => 'Username atau email wajib diisi',
            'password.required' => 'Kata sandi wajib diisi',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'message' => 'Validasi gagal',
                'errors' => $validator->errors(),
            ], 422);
        }

        $identifier = $request->input('identifier', $request->input('username'));

        // Cari berdasarkan username atau email
        $user = User::where('username', $identifier)
            ->orWhere('email', $identifier)
            ->first();

        if (! $user) {
            return response()->json([
                'success' => false,
                'message' => 'Akun tidak ditemukan atau kata sandi salah',
            ], 401);
        }

        // Cek apakah password tersimpan sudah berformat bcrypt atau plain text (data seed)
        $algo = password_get_info($user->password)['algoName'] ?? 'unknown';
        if ($algo === 'bcrypt') {
            $passwordMatches = Hash::check($request->password, $user->password);
        } else {
            $passwordMatches = hash_equals($user->password, $request->password);
            if ($passwordMatches) {
                // Otomatis upgrade plain-text seed password ke hash bcrypt
                $user->password = Hash::make($request->password);
                $user->save();
            }
        }

        if (! $passwordMatches) {
            return response()->json([
                'success' => false,
                'message' => 'Akun tidak ditemukan atau kata sandi salah',
            ], 401);
        }

        $token = $user->createToken('lost_and_found_token')->plainTextToken;

        return response()->json([
            'success' => true,
            'message' => 'Login berhasil',
            'data' => [
                'user' => [
                    'id_pengguna' => $user->id_pengguna,
                    'nama' => $user->nama,
                    'email' => $user->email,
                    'nomor_telepon' => $user->nomor_telepon,
                    'username' => $user->username,
                    'role' => $user->role,
                ],
                'token' => $token,
                'token_type' => 'Bearer',
            ],
        ]);
    }

    /**
     * Mendapatkan data profil pengguna yang sedang login
     */
    public function me(Request $request)
    {
        $user = $request->user();

        return response()->json([
            'success' => true,
            'message' => 'Profil pengguna berhasil dimuat',
            'data' => [
                'id_pengguna' => $user->id_pengguna,
                'nama' => $user->nama,
                'email' => $user->email,
                'nomor_telepon' => $user->nomor_telepon,
                'username' => $user->username,
                'role' => $user->role,
            ],
        ]);
    }

    /**
     * Memperbarui profil pengguna yang sedang login.
     */
    public function updateProfile(Request $request)
    {
        $user = $request->user();
        $validator = Validator::make($request->all(), [
            'nama' => 'sometimes|required|string|max:100',
            'email' => 'sometimes|required|email|max:100|unique:pengguna,email,'.$user->id_pengguna.',id_pengguna',
            'username' => 'sometimes|required|string|max:50|unique:pengguna,username,'.$user->id_pengguna.',id_pengguna',
            'nomor_telepon' => 'sometimes|required|string|max:15',
            'password' => 'nullable|string|min:8',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'message' => 'Validasi gagal',
                'errors' => $validator->errors(),
            ], 422);
        }

        $user->fill($request->only(['nama', 'email', 'username', 'nomor_telepon']));
        if ($request->filled('password')) {
            $user->password = Hash::make($request->password);
        }
        $user->save();

        return $this->me($request);
    }

    /**
     * Logout pengguna (mencabut token)
     */
    public function logout(Request $request)
    {
        $request->user()->currentAccessToken()->delete();

        return response()->json([
            'success' => true,
            'message' => 'Logout berhasil. Token telah dicabut.',
        ]);
    }
}
